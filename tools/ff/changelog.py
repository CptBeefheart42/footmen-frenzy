"""The changelog of a release, from the descriptions of the pull requests merged since the previous one.

A pull request lists what players notice under `## Changelog`, one change per line:

    - <map>: <area>: <what it is about>: <the change>
    - 799X: Hero: Tauren Chieftain: Shockwave damage 300 -> 250
    - Both: Item: Boots of Speed: cost 250 gold instead of 300
    - none                                        (nothing players notice)

Without that section the pull request's title counts as its line, when it starts with a map.

    python tools/ff/changelog.py <event.json>     warns when the pull request of a CI event has no usable line
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path

from repo import ROOT

MAPS = {'both': 'Both maps', '799x': '799X', 'solo': 'Solo'}
AREAS = {'hero': 'Heroes', 'troop': 'Troops', 'item': 'Items', 'building': 'Buildings', 'gold': 'Gold',
         'mode': 'Modes', 'ui': 'Interface'}
OTHER = 'Other'
PATTERN = '<map>: <area>: <what>: <change>'
COMMENT = re.compile(r'<!--.*?-->', re.S)
SECTION = re.compile(r'^##\s*Changelog\s*$(.*?)(?=^#{1,2}\s|\Z)', re.S | re.M | re.I)
BULLET = re.compile(r'\s*[-*]\s+(.*)')
IMPORTED = re.compile(r'^Import GitHub PR #\d+:\s*')


@dataclass(frozen=True)
class Entry:
    """One line of the changelog.

    Attributes:
        map: The heading of its map, a value of MAPS.
        area: The heading of its area, a value of AREAS or OTHER.
        text: The change, led by what it is about.
    """
    map: str
    area: str
    text: str


def parse(line: str) -> Entry | None:
    """Reads one line of the pattern; None when it doesn't start with a map or says nothing after it."""
    head, _, rest = line.partition(':')
    name, rest = MAPS.get(head.strip().lower()), rest.strip()
    if not name or not rest:
        return None
    head, colon, text = rest.partition(':')
    key = head.strip().lower()
    area = next((title for word, title in AREAS.items() if key in (word, title.lower())), None)
    if colon and area:
        return Entry(name, area, text.strip()) if text.strip() else None
    return Entry(name, OTHER, rest)


def section(body: str) -> str:
    """The text under a description's `## Changelog` heading without its comments; empty when there is none."""
    found = SECTION.search(COMMENT.sub('', (body or '').replace('\r\n', '\n')))
    return found.group(1).strip() if found else ''


def section_lines(text: str) -> list[str]:
    """The list items of a changelog section, each on one line however it was wrapped."""
    lines: list[str] = []
    for line in filter(str.strip, text.splitlines()):
        bullet = BULLET.match(line)
        if bullet or not lines:
            lines.append((bullet.group(1) if bullet else line).strip())
        else:
            lines[-1] += ' ' + line.strip()
    return lines


def entries(title: str, body: str) -> tuple[list[Entry], list[str]]:
    """What a pull request adds to the changelog.

    Returns:
        Its entries, and the lines that don't follow the pattern.
    """
    lines = section_lines(section(body)) or [IMPORTED.sub('', title)]
    if [line.lower().rstrip('.') for line in lines] == ['none']:
        return [], []
    read = [(line, parse(line)) for line in lines]
    return [entry for _, entry in read if entry], [line for line, entry in read if not entry]


def is_final(version: str) -> bool:
    """Whether a version is a full release (7.10.0), not a candidate (7.10.0-rc1)."""
    return '-' not in version


def base_release(releases: list[dict], version: str) -> str:
    """The release a version's changelog starts from; empty when there is no earlier one.

    A candidate continues the newest release. A full release continues the previous full one, so it repeats what its
    candidates brought; when there is none, it starts from the oldest release.

    Args:
        releases: The forge's release list (GET /releases), any order.
        version: The version being released, which a rerun may already have published.
    """
    tags = [r['tag_name'] for r in sorted(releases, key=lambda r: r.get('created_at') or '')
            if not r.get('draft') and r['tag_name'] != version and r['tag_name'][:1].isdigit()]
    if not is_final(version):
        return tags[-1] if tags else ''
    return next((tag for tag in reversed(tags) if is_final(tag)), tags[0] if tags else '')


def commits(*revisions: str, folder: Path = ROOT) -> set[str]:
    """The commits `git rev-list` finds for `revisions`.

    Raises:
        RuntimeError: This clone doesn't have them.
    """
    out = subprocess.run(['git', 'rev-list', *revisions], cwd=folder, capture_output=True, text=True)
    if out.returncode != 0:
        raise RuntimeError(f'no changelog without {" ".join(revisions)} and its history: git fetch --tags '
                           f'({out.stderr.strip()})')
    return set(out.stdout.split())


def merged_since(pulls: list[dict], release: dict, folder: Path = ROOT) -> list[dict]:
    """The pull requests merged into the checked-out branch since `release`, oldest first.

    The merge commit decides. One that no branch or tag has counts for `main` when it was merged after the release.

    Args:
        pulls: The forge's closed pull requests (GET /pulls), any order.
        release: The forge's release to start from.
        folder: The clone.
    """
    new = commits(f'refs/tags/{release["tag_name"]}..HEAD', folder=folder)
    known = commits('--branches', '--remotes', '--tags', 'HEAD', folder=folder)
    start = datetime.fromisoformat(release['created_at'])

    def counts(pull: dict) -> bool:
        commit = pull.get('merge_commit_sha')
        if commit in known:
            return commit in new
        return pull['base']['ref'] == 'main' and datetime.fromisoformat(pull['merged_at']) > start

    merged = {p['number']: p for p in pulls if p.get('merged') and counts(p)}
    return sorted(merged.values(), key=lambda p: p['merged_at'])


def render(found: list[Entry], since: str) -> str:
    """The changelog as Markdown, by map and area; empty without entries."""
    if not found:
        return ''
    parts = [f'### Changes since {since}']
    for name in MAPS.values():
        of_map = [entry for entry in dict.fromkeys(found) if entry.map == name]
        if of_map:
            parts.append(f'#### {name}')
        for area in (*AREAS.values(), OTHER):
            lines = [f'- {_lead(entry.text)}' for entry in of_map if entry.area == area]
            if lines:
                parts += [f'**{area}**', '\n'.join(lines)]
    return '\n\n'.join(parts)


def _lead(text: str) -> str:
    """The text with what it is about (the words before its first colon) in bold."""
    return re.sub(r'^([^:.]{1,40}):\s+', r'**\1:** ', text)


def changelog(pulls: list[dict], releases: list[dict], version: str, folder: Path = ROOT) -> tuple[str, list[str]]:
    """The changelog of `version`.

    Args:
        pulls: The forge's closed pull requests (GET /pulls), any order.
        releases: The forge's release list (GET /releases).
        version: The version being released.
        folder: The clone whose checked-out commit is released.

    Returns:
        The Markdown text, and what was left out of it, as `#<number> <line>`.
    """
    since = base_release(releases, version)
    if not since:
        return '', []
    found, left_out = [], []
    start = next(r for r in releases if r['tag_name'] == since)
    for pull in merged_since(pulls, start, folder):
        good, bad = entries(pull['title'], pull.get('body') or '')
        found += good
        left_out += [f'#{pull["number"]} {line}' for line in bad]
    return render(found, since), left_out


def main() -> int:
    """Warns about the pull request of a CI event; always exits 0."""
    pull = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))['pull_request']
    good, bad = entries(pull['title'], pull.get('body') or '')
    for line in bad:
        print(f'::warning::Not in the release changelog: "{line}". Under "## Changelog" in the description, write '
              f'"- {PATTERN}" ({", ".join(MAPS)}; {", ".join(AREAS)}), or "- none".')
    print(f'changelog: {len(good)} line(s)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
