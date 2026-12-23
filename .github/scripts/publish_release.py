"""Publishes build/release/ as a release of this repository, called by release.yml.

    publish_release.py <api> <tag> <commit>             on the forge (Gitea's API)
    publish_release.py --github <api> <tag> <commit>    on the public GitHub mirror

The token is in the environment variable TOKEN; without one, the GitHub release is skipped.

The release gets the notes `ff release` wrote (notes.md), is a prerelease when its tag has `-rc`, and carries every zip
of build/release/ (the maps, the wiki); GitHub also gets each map as a single .w3x file. A rerun of the same tag updates
the release and replaces its files instead of failing on the existing one. On the forge, a release published by hand
keeps its title and its text, above those notes. GitHub gets only the tag as title and the generated notes: nothing
typed on the forge and no forge account reaches it.
"""
from __future__ import annotations

import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

FOLDER = Path('build/release')
MIRROR_WAIT = 600
MIRROR_POLL = 15


def call(method: str, url: str, token: str, body: bytes | None = None, kind: str = 'application/json'):
    """One API request; returns the decoded JSON answer (None for an empty one)."""
    request = urllib.request.Request(url, body, method=method, headers={'Authorization': f'token {token}',
                                                                        'Content-Type': kind})
    with urllib.request.urlopen(request, timeout=300) as answer:
        data = answer.read()
    return json.loads(data) if data else None


def found(url: str, token: str) -> dict | None:
    """What a GET of `url` answers, or None when it does not exist."""
    try:
        return call('GET', url, token)
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise


def merged_body(body: str, notes: str) -> str:
    """The text typed into a release followed by the generated notes, which replace those of an earlier run."""
    heading = notes.splitlines()[0]
    typed = body.replace('\r\n', '\n').split(heading)[0].strip()
    return f'{typed}\n\n{notes}' if typed else notes


class Forge:
    """The releases of a repository on Gitea.

    Attributes:
        api: The repository's API address, e.g. https://forge.example/api/v1/repos/owner/repo.
        token: The access token that may write releases.
        files: The files of build/release/ a release carries, as glob patterns.
    """
    files = ('*.zip',)

    def __init__(self, api: str, token: str) -> None:
        self.api = api
        self.token = token

    def title_and_body(self, tag: str, notes: str, release: dict) -> tuple[str, str]:
        """The release's title and text, given the generated notes and the release as it is ({} for a new one)."""
        return release.get('name') or tag, merged_body(release.get('body') or '', notes)

    def target(self, commit: str) -> dict:
        """The field that says which commit a release without a tag yet belongs to."""
        return {'target_commitish': commit}

    def asset_url(self, release: dict, asset: dict) -> str:
        """The API address of one file attached to the release."""
        return f'{self.api}/releases/{release["id"]}/assets/{asset["id"]}'

    def upload(self, release: dict, path: Path) -> None:
        """Attaches one file to the release."""
        boundary = uuid.uuid4().hex
        body = (f'--{boundary}\r\nContent-Disposition: form-data; name="attachment"; filename="{path.name}"\r\n'
                'Content-Type: application/zip\r\n\r\n').encode()
        body += path.read_bytes() + f'\r\n--{boundary}--\r\n'.encode()
        call('POST', f'{self.api}/releases/{release["id"]}/assets?name={path.name}', self.token, body,
             f'multipart/form-data; boundary={boundary}')

    def publish(self, tag: str, commit: str) -> None:
        """Creates or updates the release of `tag` and replaces its files."""
        release = found(f'{self.api}/releases/tags/{tag}', self.token)
        title, body = self.title_and_body(tag, (FOLDER / 'notes.md').read_text(encoding='utf-8'), release or {})
        fields = json.dumps({'tag_name': tag, 'name': title, 'body': body, 'prerelease': '-rc' in tag,
                             **self.target(commit)}).encode()
        if release is None:
            release = call('POST', f'{self.api}/releases', self.token, fields)
        else:
            call('PATCH', f'{self.api}/releases/{release["id"]}', self.token, fields)
        paths = sorted(path for pattern in self.files for path in FOLDER.glob(pattern))
        for asset in release.get('assets') or []:
            if asset['name'] in {path.name for path in paths}:
                call('DELETE', self.asset_url(release, asset), self.token)
        for path in paths:
            self.upload(release, path)
            print(f'published {path.name}')


class GitHub(Forge):
    """The releases of the public mirror on GitHub, whose tags the forge's push mirror brings."""
    files = ('*.zip', '*.w3x')

    def title_and_body(self, tag: str, notes: str, release: dict) -> tuple[str, str]:
        """The tag and the generated notes, whatever the release says."""
        return tag, notes

    def target(self, commit: str) -> dict:
        """Nothing: the tag is there, and a commit that changes a workflow would need a token with more rights."""
        return {}

    def asset_url(self, release: dict, asset: dict) -> str:
        """The API address of one file attached to the release."""
        return f'{self.api}/releases/assets/{asset["id"]}'

    def upload(self, release: dict, path: Path) -> None:
        """Attaches one file to the release."""
        call('POST', f'{release["upload_url"].split("{")[0]}?name={path.name}', self.token, path.read_bytes(),
             'application/zip' if path.suffix == '.zip' else 'application/octet-stream')

    def tag_commit(self, tag: str) -> str | None:
        """The commit SHA that `tag` points to on the mirror, peeling annotated tag objects."""
        ref = found(f'{self.api}/git/ref/tags/{tag}', self.token)
        obj = ref['object'] if ref else None
        while obj and obj.get('type') == 'tag':
            tag_obj = found(f'{self.api}/git/tags/{obj["sha"]}', self.token)
            obj = tag_obj['object'] if tag_obj else None
        return obj['sha'] if obj else None

    def wait_for_tag(self, tag: str, commit: str) -> None:
        """Waits until the mirror has `tag` at `commit`.

        Raises:
            TimeoutError: It hasn't after MIRROR_WAIT seconds.
        """
        deadline = time.monotonic() + MIRROR_WAIT
        while True:
            if self.tag_commit(tag) == commit:
                return
            if time.monotonic() >= deadline:
                raise TimeoutError(f'the mirror does not have the tag {tag} at {commit}')
            time.sleep(MIRROR_POLL)

    def publish(self, tag: str, commit: str) -> None:
        """Publishes the release once the mirror has its tag, so that GitHub never creates the tag itself."""
        self.wait_for_tag(tag, commit)
        super().publish(tag, commit)


def main(args: list[str]) -> int:
    """Publishes on the forge, or with --github on the mirror when there is a token for it."""
    github = args[0] == '--github'
    api, tag, commit = args[1:] if github else args
    token = os.environ['TOKEN']
    if github and not token:
        print('no token for GitHub: its release is skipped')
        return 0
    (GitHub if github else Forge)(api, token).publish(tag, commit)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
