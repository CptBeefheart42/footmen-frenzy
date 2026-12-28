"""What a release is: each map's version, its fingerprint and the release notes with their manifest.

A map numbered on its own (project.json `release.own_version`, e.g. Solo 1.8) carries `<base>-<rebuild>`: a new
base starts at -1, the same base counts up when the map changed since the previous release and stays when it didn't.
Whether it changed is decided by its fingerprint: the SHA-256 of a build stamped with a placeholder version, so the
version itself doesn't count as a change (the build is reproducible). The previous release's versions and fingerprints
come from the manifest in its notes (`<!-- ff-release-manifest v1 {...} -->`), as the forge's API lists it.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
from dataclasses import asdict, dataclass
from pathlib import Path

MANIFEST = re.compile(r'<!-- ff-release-manifest v1 (\{.*?\}) -->')
PLACEHOLDER = 'FPSTAMP'
COLOUR = re.compile(r'\|c[0-9a-fA-F]{8}|\|r')
_VERSION_PARTS = re.compile(r'^v?(\d+)\.(\d+)(?:\.(\d+))?[A-Za-z]*(?:-(?:rc)?(\d+))?')


def sort_prefix(version: str, *, category: int = 0) -> str:
    """Invisible WC3 colour-code prefix `|c<8-hex>|r` so the Create Game map list sorts newest versions on top.

    WC3 sorts maps lexicographically ascending by the raw map title string (including colour codes), while
    Reforged's `getColorFormattedString` and Classic WC3 render an empty `|cXXXXXXXX|r` span as zero width.
    Encoding `(major, minor, patch, stage)` into an inverted 28-bit integer (`0x0FFFFFFF - rank`) makes newer
    versions sort first within each category:
      - 0x0: 799X releases & release candidates (`|c0...|r`)
      - 0x1: Solo releases (`|c1...|r`)
      - 0xe: 799X playtest / untagged `TEST_` builds (`|ce...|r`)
      - 0xf: Solo playtest / untagged `TEST_` builds (`|cf...|r`)
    All categories sort above legacy `|cffffcc00` maps. Within a version, a full release (stage 255) sorts above
    its `-rcN` candidates (stage N), and higher N sorts above lower N.
    """
    match = _VERSION_PARTS.match(version)
    if match:
        major = min(int(match.group(1)), 63)
        minor = min(int(match.group(2)), 255)
        patch = min(int(match.group(3) or 0), 63)
        if match.group(4) is not None:
            stage = min(int(match.group(4)), 254)
        elif '-' in version:
            stage = 0
        else:
            stage = 255
        rank = (major << 22) | (minor << 14) | (patch << 8) | stage
    else:
        rank = 0
    return f'|c{category & 0xF:x}{0x0FFFFFFF - rank:07x}|r'


def base_version_from_git(folder: Path) -> str:
    """Base `x.y.z` version from the nearest numeric git tag (e.g. `7.10.0-rc4` -> `7.10.0`), or `0.0.0`."""
    out = subprocess.run(['git', 'describe', '--tags', '--abbrev=0', '--match', '[0-9]*'],
                         cwd=folder, capture_output=True, text=True)
    if out.returncode != 0:
        return '0.0.0'
    tag = out.stdout.strip().lstrip('v')
    base = tag.split('-', 1)[0]
    return base if re.fullmatch(r'\d+\.\d+(?:\.\d+)?', base) else '0.0.0'


def short_git_hash(folder: Path) -> str:
    """Short git commit hash of HEAD (e.g. `4b59fec`), or `dev` outside a git checkout."""
    out = subprocess.run(['git', 'rev-parse', '--short', 'HEAD'], cwd=folder, capture_output=True, text=True)
    return out.stdout.strip() if out.returncode == 0 and out.stdout.strip() else 'dev'


def playtest_names(proj, base_version: str, git_hash: str) -> tuple[str, str]:
    """File name and in-game title for a playtest / untagged build: `TEST_Footmen_Frenzy_<x.y.z>_<hash>.w3x`."""
    is_solo = bool(proj.release.own_version) or '_solo_' in proj.release.file.lower()
    version = proj.release.own_version or base_version
    if is_solo:
        file = f'TEST_Footmen_Frenzy_Solo_{version}_{git_hash}.w3x'
        title = f'{sort_prefix(version, category=0xf)}|cffff4444[TEST]|r Footmen Frenzy Solo {version}_{git_hash}'
    else:
        file = f'TEST_Footmen_Frenzy_{version}_{git_hash}.w3x'
        title = f'{sort_prefix(version, category=0xe)}|cffff4444[TEST]|r Reforged Footmen {version}_{git_hash}'
    return file, title


@dataclass(frozen=True)
class ReleasedMap:
    """One map of a release.

    Attributes:
        version: The map's version, e.g. 7.9.9X-rc1 or 1.8-2.
        file: The map's file name.
        title: The map name in the lobby (colour codes included).
        author: The map's authors.
        fingerprint: The SHA-256 of its placeholder build, for maps numbered on their own; empty otherwise.
        contributors: Who else worked on the map; empty = nobody named.
    """
    version: str
    file: str
    title: str
    author: str = ''
    fingerprint: str = ''
    contributors: str = ''


def previous_manifest(releases: list[dict], tag: str) -> dict:
    """The manifest of the newest published release other than `tag` that has one; {} when none has.

    Args:
        releases: The forge's release list (GET /releases), any order.
        tag: The tag being released, which a rerun may already have published.
    """
    published = [r for r in releases if not r.get('draft') and r.get('tag_name') != tag]
    for release in sorted(published, key=lambda r: r.get('created_at') or '', reverse=True):
        found = MANIFEST.search(release.get('body') or '')
        if found:
            try:
                return json.loads(found.group(1))
            except json.JSONDecodeError:
                continue
    return {}


def own_version(base: str, previous: str, changed: bool) -> str:
    """The next `<base>-<rebuild>` of a map numbered on its own.

    Args:
        base: The map's base version (project.json `release.own_version`).
        previous: Its version in the previous release; empty when it had none.
        changed: Whether its fingerprint differs from the previous release's.

    Raises:
        ValueError: The previous release has a newer base.
    """
    prev_base, _, prev_rebuild = previous.rpartition('-')
    if not previous or not prev_rebuild.isdigit():
        return f'{base}-1'
    if prev_base == base:
        return previous if not changed else f'{base}-{int(prev_rebuild) + 1}'
    if _version_key(prev_base) > _version_key(base):
        raise ValueError(f'the base version {base} is older than the released {previous}')
    return f'{base}-1'


def _version_key(version: str) -> list:
    return [int(part) if part.isdigit() else part for part in re.split(r'[.-]', version)]


def fingerprint(path: Path) -> str:
    """The fingerprint of a placeholder build."""
    return 'fpv1:' + hashlib.sha256(path.read_bytes()).hexdigest()


def notes(tag: str, archive: str, maps: dict[str, ReleasedMap], text: str = '') -> str:
    """The release notes: what to download, a table of the maps, their contributors, optional text and the manifest.

    Args:
        tag: The release's tag.
        archive: The file name of the map zip.
        maps: The released maps by project name.
        text: The release's own "What's new" text (Markdown), if any.
    """
    rows = [f'| {COLOUR.sub("", m.title)} | {m.version} | {m.file} | {m.author} |' for m in maps.values()]
    manifest = json.dumps({'maps': {name: asdict(m) for name, m in maps.items()}}, separators=(',', ':'))
    parts = [f'## Footmen Frenzy {tag}', f'Download **{archive}** and put the maps in `Documents/Warcraft III/Maps`.',
             '| Map | Version | File | Authors |\n|---|---|---|---|\n' + '\n'.join(rows)]
    parts += [f'Contributors to {COLOUR.sub("", m.title)}: {m.contributors}' for m in maps.values() if m.contributors]
    if text.strip():
        parts.append(text.strip())
    parts.append(f'<!-- ff-release-manifest v1 {manifest} -->')
    return '\n\n'.join(parts) + '\n'
