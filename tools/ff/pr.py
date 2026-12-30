"""Bringing a contributor's pull request in safely: its code never runs on this machine outside a sandbox.

`ff pr fetch <N>` copies pull request N of the public GitHub repository into a separate throwaway clone
(build/pr/<N>/repo, its own .git: nothing it contains can reach this repository's git hooks or settings) and prints
what it changes, the paths that run code or instruct AI tools first. Nothing of it is run.

`ff pr check <N>` runs `ff check` on that clone in a container built from THIS repository's Dockerfile (not the pull
request's), with no network, no environment secrets and only the clone mounted. The tools' caches (.tools) are
copied in, so the build works offline.

`ff pr land <N>` rebases the fetched pull request linearly onto the forge's `main`, updates the contributor's GitHub
PR branch when maintainer edits are allowed (so GitHub auto-marks it Merged on mirror push), pushes `pr/<N>` to Gitea
and opens the Gitea pull request. Passing `--merge` rebase-merges the Gitea PR once CI is green and triggers the push
mirror.
"""
from __future__ import annotations

import base64
import json
import os
import re
import shutil
import subprocess
import urllib.error
import urllib.request
from pathlib import Path

import changelog
from repo import BUILD, ROOT, setting

GITHUB = 'https://github.com/CptBeefheart42/footmen-frenzy'
IMAGE = 'footmen-frenzy-check'
# Paths whose changes run code on a maintainer's machine or in CI, or instruct AI tools: read these first.
RISKY = ('tools/', 'tests/', '.github/', '.githooks/', '.agents/', '.claude/', 'Dockerfile', 'ff', 'ff.cmd',
         'AGENTS.md', 'CLAUDE.md', 'CONTRIBUTING.md', 'shared_code.py', '.gitattributes')


def folder(number: int) -> Path:
    """The throwaway clone of pull request `number`."""
    return BUILD / 'pr' / str(number) / 'repo'


def git(*args: str, cwd: Path) -> str:
    """Runs git without any hook or the user's configured helpers; returns its output."""
    result = subprocess.run(['git', '-c', 'core.hooksPath=/dev/null', *args], cwd=cwd, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(f'git {" ".join(args)}: {result.stderr.strip()}')
    return result.stdout


def fetch(number: int) -> list[str]:
    """Clones this repository (its checked-out commit as `main`) into build/pr/<N>/repo and checks out pull request N.

    Returns:
        The changed paths (`git diff --name-status`), risky paths first.
    """
    clone = folder(number)
    shutil.rmtree(clone.parent, ignore_errors=True)
    clone.parent.mkdir(parents=True)
    head = git('rev-parse', 'HEAD', cwd=ROOT).strip()
    git('clone', '--quiet', '--no-hardlinks', '--no-checkout', str(ROOT), str(clone), cwd=ROOT)
    git('checkout', '--quiet', '-B', 'main', head, cwd=clone)
    url = setting('github_repo', 'FF_GITHUB_REPO') or GITHUB
    git('remote', 'set-url', 'origin', url, cwd=clone)  # the clone keeps no link to this folder
    git('fetch', '--quiet', url, f'pull/{number}/head:pr-{number}', cwd=clone)
    git('checkout', '--quiet', f'pr-{number}', cwd=clone)
    changed = git('diff', '--name-status', 'main...HEAD', cwd=clone).splitlines()
    return sorted(changed, key=lambda line: (not is_risky(line.split('\t')[-1]), line.split('\t')[-1]))


def is_risky(path: str) -> bool:
    """Whether a changed path runs code or instructs AI tools."""
    return path in RISKY or path.startswith(tuple(p for p in RISKY if p.endswith('/')))


def check(number: int) -> int:
    """Runs ff check on the pull request's clone in an offline container; returns its exit code."""
    clone = folder(number)
    if not clone.is_dir():
        raise RuntimeError(f'pull request {number} is not fetched: ff pr fetch {number}')
    with (ROOT / 'Dockerfile').open('rb') as dockerfile:
        if subprocess.run(['docker', 'build', '-q', '-t', IMAGE, '-'], stdin=dockerfile).returncode != 0:
            return 1
    tools = clone / '.tools'
    shutil.rmtree(tools, ignore_errors=True)
    if (ROOT / '.tools').is_dir():
        shutil.copytree(ROOT / '.tools', tools, symlinks=False)
    user = ['--user', f'{os.getuid()}:{os.getgid()}'] if hasattr(os, 'getuid') else []
    return subprocess.run(['docker', 'run', '--rm', '--network', 'none', *user, '-v', f'{clone}:/repo', '-w', '/repo',
                           '-e', 'NUGET_PACKAGES=/repo/.tools/nuget', IMAGE, 'python3', 'tools/ff', 'check']).returncode


def api_json(url: str, method: str = 'GET', token: str = '', scheme: str = 'Bearer', data: dict | None = None) -> dict | list:
    """Calls a JSON HTTP API endpoint and returns the decoded response (or `{}` on 204)."""
    headers = {'User-Agent': 'ff-pr', 'Accept': 'application/json'}
    if token:
        headers['Authorization'] = f'{scheme} {token}'
    body = None
    if data is not None:
        headers['Content-Type'] = 'application/json'
        body = json.dumps(data).encode('utf-8')
    request = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as err:
        detail = err.read().decode('utf-8', errors='replace').strip()
        raise RuntimeError(f'{method} {url}: HTTP {err.code} {detail}') from err


def github_slug(url: str) -> str:
    """Extracts `owner/repo` from a GitHub clone or web URL."""
    match = re.search(r'github\.com[:/]([^/]+/[^/]+?)(?:\.git)?/?$', url)
    if not match:
        raise RuntimeError(f'not a GitHub repository URL: {url}')
    return match.group(1)


def gitea_target(remote_url: str) -> tuple[str, str]:
    """Returns `(api_base, owner/repo)` for the Gitea forge remote (`FF_GITEA_URL` overrides the base URL)."""
    match = re.search(r'(?:ssh://(?:[^@]+@)?|https?://)([^/:]+)(?::(\d+))?/([^/]+/[^/]+?)(?:\.git)?/?$', remote_url)
    if not match:
        raise RuntimeError(f'cannot parse Gitea remote URL: {remote_url}')
    host, port, slug = match.groups()
    base = (setting('gitea_url', 'FF_GITEA_URL') or '').rstrip('/')
    if not base:
        base = f'http://{host}:3000' if remote_url.startswith('ssh://') else f'http://{host}{":" + port if port else ""}'
    return f'{base}/api/v1', slug


def rebase_onto_main(number: int, base_sha: str) -> str:
    """Rebases the fetched pull request in `build/pr/<N>/repo` linearly onto `base_sha`; returns the new HEAD SHA."""
    clone = folder(number)
    if not clone.is_dir():
        raise RuntimeError(f'pull request {number} is not fetched: ff pr fetch {number}')
    git('fetch', '--quiet', str(ROOT), base_sha, cwd=clone)
    git('checkout', '--quiet', '-B', 'main', 'FETCH_HEAD', cwd=clone)
    git('checkout', '--quiet', f'pr-{number}', cwd=clone)
    try:
        git('rebase', '--quiet', 'main', cwd=clone)
    except RuntimeError:
        subprocess.run(['git', '-c', 'core.hooksPath=/dev/null', 'rebase', '--abort'], cwd=clone, capture_output=True)
        raise RuntimeError(f'pull request {number} does not rebase cleanly onto main')
    return git('rev-parse', 'HEAD', cwd=clone).strip()


def update_contributor_branch(clone: Path, fork_url: str, head_ref: str, old_sha: str, token: str = '') -> None:
    """Force-with-lease pushes the rebased HEAD back to the contributor's PR branch so GitHub auto-marks it Merged."""
    args = ['git', '-c', 'core.hooksPath=/dev/null']
    if token and fork_url.startswith('https://'):
        basic = base64.b64encode(f'x-access-token:{token}'.encode('utf-8')).decode('ascii')
        args += ['-c', f'http.extraHeader=AUTHORIZATION: basic {basic}']
    args += ['push', '--quiet', f'--force-with-lease=refs/heads/{head_ref}:{old_sha}',
             fork_url, f'HEAD:refs/heads/{head_ref}']
    result = subprocess.run(args, cwd=clone, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(f'push to contributor branch {head_ref} failed: {result.stderr.strip()}')


def open_gitea_pr(api_base: str, repo_slug: str, gh_pr: dict, github_url: str, token: str) -> dict:
    """Returns the existing open Gitea PR for `pr/<N>`, or creates one that keeps the GitHub PR's changelog lines."""
    number = gh_pr['number']
    pulls = api_json(f'{api_base}/repos/{repo_slug}/pulls?state=open', token=token, scheme='token')
    for existing in pulls:
        if existing.get('head', {}).get('ref') == f'pr/{number}':
            return existing
    body = (f'Imported from {github_url}/pull/{number} (rebased linearly onto `main`).\n\n'
            'Merge with **Fast-Forward Only** once CI is green, then sync the push mirror.')
    changes = changelog.section(gh_pr.get('body') or '')
    if changes:
        body += f'\n\n## Changelog\n\n{changes}'
    return api_json(
        f'{api_base}/repos/{repo_slug}/pulls',
        method='POST',
        token=token,
        scheme='token',
        data={'title': f'Import GitHub PR #{number}: {gh_pr["title"]}', 'head': f'pr/{number}', 'base': 'main', 'body': body},
    )


def merge_gitea_pr(api_base: str, repo_slug: str, pr_number: int, token: str) -> None:
    """Fast-forward merges the Gitea PR (linear history, no commit rewrite) and triggers the push mirror to GitHub."""
    api_json(
        f'{api_base}/repos/{repo_slug}/pulls/{pr_number}/merge',
        method='POST',
        token=token,
        scheme='token',
        data={'Do': 'fast-forward-only', 'delete_branch_after_merge': True},
    )
    api_json(f'{api_base}/repos/{repo_slug}/push_mirrors-sync', method='POST', token=token, scheme='token')


def land(number: int, merge: bool = False) -> dict:
    """Rebases PR `number` onto Gitea `main`, updates the contributor branch if allowed, and opens/merges on Gitea.

    Args:
        number: The GitHub pull request number (already fetched with `ff pr fetch <N>`).
        merge: If True, also rebase-merge the Gitea PR and trigger the push mirror to GitHub.

    Returns:
        Summary dictionary with `sha`, `gitea_pr`, `updated_github_branch`, and `merged`.
    """
    gitea_token = os.environ.get('GITEA_TOKEN', '')
    if not gitea_token:
        raise RuntimeError('GITEA_TOKEN is required for ff pr land')
    gh_token = os.environ.get('GH_TOKEN', '')
    gh_url = (setting('github_repo', 'FF_GITHUB_REPO') or GITHUB).rstrip('/')
    gh_slug = github_slug(gh_url)

    git('fetch', '--quiet', 'origin', 'main', cwd=ROOT)
    base_sha = git('rev-parse', 'origin/main', cwd=ROOT).strip()
    new_sha = rebase_onto_main(number, base_sha)

    gh_pr = api_json(f'https://api.github.com/repos/{gh_slug}/pulls/{number}', token=gh_token)
    head_ref = gh_pr['head']['ref']
    old_sha = gh_pr['head']['sha']
    fork_url = (gh_pr['head'].get('repo') or {}).get('clone_url', '')
    updated_branch = False
    if gh_pr.get('maintainer_can_modify') and fork_url and gh_token:
        if new_sha != old_sha:
            update_contributor_branch(folder(number), fork_url, head_ref, old_sha, token=gh_token)
        updated_branch = True

    forge_remote = git('remote', 'get-url', 'origin', cwd=ROOT).strip()
    git('push', '--quiet', '--force', forge_remote, f'HEAD:refs/heads/pr/{number}', cwd=folder(number))
    api_base, gitea_slug = gitea_target(forge_remote)
    gitea_pr = open_gitea_pr(api_base, gitea_slug, gh_pr, gh_url, gitea_token)

    merged = False
    if merge:
        merge_gitea_pr(api_base, gitea_slug, gitea_pr['number'], gitea_token)
        merged = True
        if not updated_branch and gh_token:
            note = f'Merged linearly on our forge (`{new_sha[:10]}`) and synced to `main` — thanks!'
            api_json(f'https://api.github.com/repos/{gh_slug}/issues/{number}/comments',
                     method='POST', token=gh_token, data={'body': note})
            api_json(f'https://api.github.com/repos/{gh_slug}/pulls/{number}',
                     method='PATCH', token=gh_token, data={'state': 'closed'})

    return {'sha': new_sha, 'gitea_pr': gitea_pr['html_url'], 'updated_github_branch': updated_branch, 'merged': merged}
