"""Commit lint: flags e-mail addresses, local home-folder paths and the words listed under "lint_words" in ff.local.json,
in the files about to be committed and in the names and addresses commits carry (author, committer)."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

from repo import ROOT

PATTERNS = [
    # (GitHub's no-reply addresses and the domains reserved for examples are fine)
    (re.compile(r'[A-Za-z0-9._%+-]+@(?!users\.noreply\.github\.com|example\.(?:org|com|net)\b)[A-Za-z0-9-]+\.[A-Za-z]{2,}'),
     'an e-mail address'),
    # (Proton's Windows user, steamuser, is the same on every machine)
    (re.compile(r'(?i)\b[A-Z]:[\\/]+Users[\\/]+(?!steamuser\b)[^\\/\s"]+'), 'a Windows user folder'),
    (re.compile(r'/home/[a-z_][a-z0-9_-]*/'), 'a Linux home folder'),
]
# Files whose matches are data (Battle.net names in the bot lists, upstream license texts).
ALLOWED = ('data/', 'projects/', 'shared/')


def lint_words() -> list[str]:
    """The extra words to flag, from "lint_words" in ff.local.json."""
    config = ROOT / 'ff.local.json'
    return json.loads(config.read_text(encoding='utf-8')).get('lint_words', []) if config.is_file() else []


def scan(files: list[str]) -> list[str]:
    """Returns one line per finding: `<file>:<line>: <what>`.

    Args:
        files: Repository-relative paths to look at.
    """
    words = [w for w in lint_words() if w]
    findings = []
    for name in files:
        path = ROOT / name
        if not path.is_file() or path.stat().st_size > 5_000_000:
            continue
        try:
            text = path.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for word in words:
                if word.lower() in line.lower():
                    findings.append(f'{name}:{number}: a word from lint_words')
            if name.startswith(ALLOWED):
                continue
            for pattern, what in PATTERNS:
                if pattern.search(line):
                    findings.append(f'{name}:{number}: {what}')
    return findings


def tracked_and_staged() -> list[str]:
    """Every file git tracks or has staged."""
    out = subprocess.run(['git', 'ls-files', '-z', '--cached'], cwd=ROOT, capture_output=True, check=True).stdout
    return [f for f in out.decode().split('\0') if f]


NOREPLY = re.compile(r'<[^<>@]+@users\.noreply\.github\.com>')


def identity_findings(identities: list[str], own: bool = False) -> list[str]:
    """Returns one line per identity (`Name <address>`) that contains a word from lint_words.

    Args:
        identities: Authors and committers, as git prints them.
        own: They are the identity this clone commits with, which must also use a GitHub no-reply address.
    """
    words = [w.lower() for w in lint_words() if w]
    findings = []
    for identity in identities:
        if any(word in identity.lower() for word in words):
            findings.append(f'{identity.split("<")[0].strip() or identity}: a word from lint_words')
        elif own and not NOREPLY.search(identity):
            findings.append(f'{identity}: not a GitHub no-reply address (user.email)')
    return findings


def own_identities() -> list[str]:
    """The author and committer this clone's next commit would carry (`Name <address>`, without the date)."""
    out = []
    for var in ('GIT_AUTHOR_IDENT', 'GIT_COMMITTER_IDENT'):
        ident = subprocess.run(['git', 'var', var], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        out.append(ident.rsplit('>', 1)[0] + '>' if '>' in ident else ident)
    return out


def pushed_identities(revisions: list[str]) -> list[str]:
    """The authors and committers of the commits `git rev-list <revisions>` lists (e.g. `<old>..<new>`)."""
    out = subprocess.run(['git', 'log', '--format=%an <%ae>%n%cn <%ce>', *revisions], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    return sorted({line for line in out.splitlines() if line})


def committer_findings(revisions: list[str]) -> list[str]:
    """Returns one line per commit whose committer has no GitHub no-reply address, without repeating that identity.

    Args:
        revisions: What `git log` selects the commits with (e.g. `origin/main..HEAD`).
    """
    out = subprocess.run(['git', 'log', '--format=%h%x09%cn <%ce>%x09%s', *revisions], cwd=ROOT,
                         capture_output=True, text=True, check=True).stdout
    commits = [line.split('\t', 2) for line in out.splitlines()]
    return [f'{sha} {subject}' for sha, committer, subject in commits if not NOREPLY.search(committer)]


def main(revisions: list[str]) -> int:
    """Checks the committers of `revisions`; returns 1 when one has another address."""
    found = committer_findings(revisions)
    if found:
        print('commits whose committer has no GitHub no-reply address:\n' + '\n'.join(found) +
              '\nThe forge puts the signed-in account there when a branch is updated or rebased on its website.\n'
              'Commit them again with your no-reply identity (git rebase --force-rebase <base>) and push.')
        return 1
    print('every committer has a GitHub no-reply address')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
