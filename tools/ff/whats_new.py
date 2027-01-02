"""Turns the newest release notes into the texts of the map's "What's new" page (Settings window, F9).

docs/release-notes/<tag>.md has one section per comparison: `### Changes since <tag>`, the newest version's own changes
first, then everything since the last stable version, when that is another one. Each becomes one list of the page. Inside a section, `#### <map>`
starts a part for one map only.
"""
from __future__ import annotations

import dataclasses
import re
from pathlib import Path

GOLD = '|cfffcd312'
# Warcraft III crashes when a saved game holds a longer string than 1023 characters
LINE_MAX = 900
LISTS = 2
_SECTION = re.compile(r'^### Changes since (\S+)\s*$', re.M)
_CODES = re.compile(r' ?\((?:`[A-Za-z0-9]{4}`(?:, |/)?)+\)')
_LEAD = re.compile(r'\*\*(.+?):\*\*')


@dataclasses.dataclass(frozen=True)
class News:
    """One list of the page.

    Attributes:
        title: What its button says.
        since: The version it compares with.
        lines: Its paragraphs, with the game's colour codes.
    """
    title: str
    since: str
    lines: list[str]


def version_key(tag: str) -> tuple:
    """Sorts release tags: 7.10.0-rc5 before 7.10.0 before 7.11.0-rc1."""
    version, _, candidate = tag.partition('-rc')
    return ([int(n) for n in re.findall(r'\d+', version)], int(candidate) if candidate else 10 ** 6)


def newest_notes(folder: Path) -> Path:
    """The release notes file with the highest version in `folder`."""
    return max(folder.glob('*.md'), key=lambda p: version_key(p.stem))


def check_version(folder: Path, version: str) -> None:
    """Makes sure that a release's own notes are the newest: its page "What's new" shows them.

    Raises:
        ValueError: The newest notes are for another version.
    """
    newest = newest_notes(folder)
    if newest.stem != version:
        raise ValueError(f'the newest release notes are {newest.name}, and the page "What\'s new" of {version} would show them: '
                         f'write docs/release-notes/{version}.md')


def plain(text: str) -> str:
    """A line of the notes as the game shows it: object codes, code marks and bold marks left out."""
    text = _CODES.sub('', text).replace('|', '||')
    text = _LEAD.sub(lambda m: f'{GOLD}{m[1]}:|r', text, count=1) if text.startswith('**') else text
    return re.sub(r'\*\*|`|(?<!\w)\*(?=\w)|(?<=\w)\*(?!\w)', '', text).strip()


def split(text: str) -> list[str]:
    """Cuts a text that is too long for one string at a space."""
    parts = []
    while len(text.encode()) > LINE_MAX:
        cut = text.rfind(' ', 0, LINE_MAX // 2)
        parts.append(text[:cut])
        text = text[cut + 1:]
    return [*parts, text]


def lines_of(section: str, map_type: str) -> list[str]:
    """The paragraphs of a section that are about the map `map_type`."""
    lines, wanted, skipped = [], True, False
    for raw in section.splitlines():
        line = raw.strip()
        if line.startswith('#### '):
            wanted = line[5:].strip() in (map_type, 'Both')
        elif not wanted or not line or line.startswith('>'):
            continue
        elif line.startswith('- '):
            if not skipped:
                lines += split('- ' + plain(line[2:]))
        elif re.fullmatch(r'\*\*[^*]+\*\*', line):
            # a list of what stayed the same is no news
            skipped = 'Unchanged' in line
            if not skipped:
                lines += ([' '] if lines else []) + [GOLD + line.strip('*') + '|r']
        elif not skipped:
            lines += split(plain(line))
    return lines


def news(path: Path, map_type: str) -> list[News]:
    """The lists of a release notes file.

    Raises:
        ValueError: The file has no `### Changes since <tag>` section, or nothing in it is about this map.
    """
    parts = _SECTION.split(path.read_text(encoding='utf-8'))
    found = [(since, lines_of(text, map_type)) for since, text in zip(parts[1::2], parts[2::2])][:LISTS]
    if not found or not all(lines for _, lines in found):
        raise ValueError(f'{path.name}: no changes for {map_type} under "### Changes since <tag>"')
    result = [News('All since ' + since.partition('-')[0], since, lines) for since, lines in found]
    return [dataclasses.replace(result[0], title='New in ' + path.stem), *result[1:]]


def jass_string(text: str) -> str:
    """The text as a string of the map's script."""
    return '"' + text.replace('\\', '\\\\').replace('"', '\\"') + '"'


def addon(path: Path, map_type: str) -> str:
    """The addon with the page's texts: FF_NEWS_title/from per list, and FF_NEWS_line with the list each belongs to."""
    lists = news(path, map_type)
    sets, count = [], 0
    for number, entry in enumerate(lists, 1):
        sets += [f'set FF_NEWS_title[{number}] = {jass_string(entry.title)}', f'set FF_NEWS_from[{number}] = {jass_string(entry.since)}']
        for line in entry.lines:
            count += 1
            sets += [f'set FF_NEWS_list[{count}] = {number}', f'set FF_NEWS_line[{count}] = {jass_string(line)}']
    return (f'// The texts of the page "What\'s new", made by ff build from docs/release-notes/{path.name}.\n'
            'globals\n'
            f'    constant integer FF_NEWS_LISTS = {len(lists)}\n'
            f'    constant integer FF_NEWS_LINES = {count}\n'
            '    string array FF_NEWS_title\n    string array FF_NEWS_from\n'
            '    string array FF_NEWS_line\n    integer array FF_NEWS_list\n'
            'endglobals\n\n'
            'function FF_NEWS_Init takes nothing returns nothing\n'
            + ''.join(f'    {line}\n' for line in sets) + 'endfunction\n')
