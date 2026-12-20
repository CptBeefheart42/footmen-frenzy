"""Sphinx requirements documentation: traceability checks (stdlib only) and HTML build.

Parses MyST `{req}` directives in `docs/requirements/*.md`, verifies every requirement has a unique
`REQ-<AREA>-<NNN>` ID, valid metadata, and existing `:tests:` paths, and checks that every
`req: REQ-...` tag in `tests/` references a defined requirement.
"""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

from repo import BUILD, ROOT

DOCS_DIR = ROOT / 'docs'
REQ_DIR = DOCS_DIR / 'requirements'
OUT_DIR = BUILD / 'docs' / 'html'

ID_RE = re.compile(r'^REQ-[A-Z]+-[0-9]{3}$')
DIRECTIVE_RE = re.compile(r'^(`{3,4})\{req\}\s*(.+?)\s*$')
OPTION_RE = re.compile(r'^:([a-z_]+):\s*(.*?)\s*$')
TEST_TAG_RE = re.compile(r'^\s*(?:#|--|//)\s*req:\s*([^\n]+)')

VALID_STATUS = {'active', 'draft', 'deprecated'}
VALID_MAP = {'9v3', 'solo', 'both'}
VALID_PRIORITY = {'P0', 'P1', 'P2', 'P3'}
VALID_COVERAGE = {'e2e', 'sim', 'unit', 'none'}
TEST_SUFFIXES = {'.py', '.lua', '.j'}


@dataclass
class Requirement:
    """One `{req}` directive parsed from `docs/requirements/*.md`."""
    req_id: str
    title: str
    path: Path
    line: int
    status: str = ''
    map_scope: str = ''
    priority: str = ''
    coverage: str = ''
    tests: list[str] = field(default_factory=list)


def parse_file(path: Path) -> tuple[list[Requirement], list[str]]:
    """Parses every `{req}` block in one MyST Markdown file."""
    reqs: list[Requirement] = []
    errors: list[str] = []
    lines = path.read_text(encoding='utf-8').splitlines()
    i = 0
    while i < len(lines):
        m = DIRECTIVE_RE.match(lines[i])
        if not m:
            i += 1
            continue
        fence, title = m.group(1), m.group(2)
        start_line = i + 1
        i += 1
        opts: dict[str, str] = {}
        while i < len(lines) and lines[i].strip() != fence:
            om = OPTION_RE.match(lines[i])
            if om and not opts.get('_body_started'):
                opts[om.group(1)] = om.group(2)
            elif lines[i].strip() == '':
                opts['_body_started'] = '1'
            i += 1
        if i >= len(lines):
            errors.append(f'{path}:{start_line}: unclosed {{req}} block "{title}"')
            break
        i += 1
        raw_tests = [t.strip() for t in opts.get('tests', '').split(',') if t.strip()]
        reqs.append(Requirement(
            req_id=opts.get('id', ''),
            title=title,
            path=path,
            line=start_line,
            status=opts.get('status', ''),
            map_scope=opts.get('map', ''),
            priority=opts.get('priority', ''),
            coverage=opts.get('coverage', ''),
            tests=raw_tests,
        ))
    return reqs, errors


def scan_test_tags(tests_dir: Path) -> list[tuple[Path, int, str]]:
    """Finds every `# req:` / `-- req:` / `// req:` requirement tag across test files."""
    found: list[tuple[Path, int, str]] = []
    if not tests_dir.is_dir():
        return found
    for path in sorted(tests_dir.rglob('*')):
        if not path.is_file() or path.suffix not in TEST_SUFFIXES:
            continue
        for lineno, line in enumerate(path.read_text(encoding='utf-8', errors='replace').splitlines(), 1):
            m = TEST_TAG_RE.search(line)
            if not m:
                continue
            for token in re.split(r'[,\s]+', m.group(1).strip()):
                if token:
                    found.append((path, lineno, token))
    return found


def check(root: Path = ROOT) -> tuple[list[Requirement], list[str]]:
    """Validates all requirement files and test traceability links under `root`."""
    req_dir = root / 'docs' / 'requirements'
    tests_dir = root / 'tests'
    reqs: list[Requirement] = []
    errors: list[str] = []

    if not req_dir.is_dir():
        return [], [f'missing requirements directory: {req_dir}']

    for path in sorted(req_dir.glob('*.md')):
        file_reqs, file_errors = parse_file(path)
        reqs.extend(file_reqs)
        errors.extend(file_errors)

    by_id: dict[str, Requirement] = {}
    for r in reqs:
        loc = f'{r.path.relative_to(root)}:{r.line}'
        if not ID_RE.match(r.req_id):
            errors.append(f'{loc}: invalid or missing :id: "{r.req_id}" (expected REQ-<AREA>-<NNN>)')
        elif r.req_id in by_id:
            prev = by_id[r.req_id]
            errors.append(f'{loc}: duplicate requirement ID {r.req_id} (already at {prev.path.relative_to(root)}:{prev.line})')
        else:
            by_id[r.req_id] = r
        if r.status not in VALID_STATUS:
            errors.append(f'{loc} ({r.req_id}): invalid :status: "{r.status}" (expected one of {sorted(VALID_STATUS)})')
        if r.map_scope not in VALID_MAP:
            errors.append(f'{loc} ({r.req_id}): invalid :map: "{r.map_scope}" (expected one of {sorted(VALID_MAP)})')
        if r.priority not in VALID_PRIORITY:
            errors.append(f'{loc} ({r.req_id}): invalid :priority: "{r.priority}" (expected one of {sorted(VALID_PRIORITY)})')
        if r.coverage not in VALID_COVERAGE:
            errors.append(f'{loc} ({r.req_id}): invalid :coverage: "{r.coverage}" (expected one of {sorted(VALID_COVERAGE)})')
        if r.coverage != 'none' and not r.tests:
            errors.append(f'{loc} ({r.req_id}): :coverage: is "{r.coverage}" but :tests: is empty')
        for rel in r.tests:
            if not (root / rel).exists():
                errors.append(f'{loc} ({r.req_id}): test path does not exist: {rel}')

    for path, lineno, req_id in scan_test_tags(tests_dir):
        if req_id not in by_id:
            errors.append(f'{path.relative_to(root)}:{lineno}: unknown requirement tag "{req_id}"')

    return reqs, errors


def summary(reqs: list[Requirement]) -> str:
    """One-line coverage breakdown of parsed requirements."""
    counts = {k: 0 for k in ('e2e', 'sim', 'unit', 'none')}
    for r in reqs:
        if r.coverage in counts:
            counts[r.coverage] += 1
    parts = ', '.join(f'{k}: {counts[k]}' for k in ('e2e', 'sim', 'unit', 'none'))
    return f'requirements: {len(reqs)} total ({parts})'


def build_html(out: Path = OUT_DIR) -> int:
    """Builds the Sphinx HTML documentation into `out`."""
    out.mkdir(parents=True, exist_ok=True)
    sphinx = shutil.which('sphinx-build')
    if sphinx:
        cmd = [sphinx, '-W', '--keep-going', '-b', 'html', str(DOCS_DIR), str(out)]
    elif shutil.which('uv'):
        py = f'{sys.version_info.major}.{sys.version_info.minor}'
        cmd = [
            shutil.which('uv'), 'run', '--no-project', '--python', py,
            '--with-requirements', str(DOCS_DIR / 'requirements.txt'),
            'sphinx-build', '-W', '--keep-going', '-b', 'html', str(DOCS_DIR), str(out),
        ]
    else:
        raise RuntimeError(
            'sphinx-build is not installed (install with `pip install -r docs/requirements.txt` or install `uv`)'
        )
    return subprocess.run(cmd, cwd=ROOT).returncode
