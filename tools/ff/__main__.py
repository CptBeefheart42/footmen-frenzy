"""ff: the one command for working on the maps, the same on Windows and Linux.

    ff doctor                     what is installed, what is missing
    ff setup                      install pjass and Lua into .tools/
    ff build <map> [--name F]     build a map into build/<map>/ (default: TEST_Footmen_Frenzy_<x.y.z>_<hash>.w3x)
    ff install <map> [--name F]   build, then put it into the Warcraft III Tests folder
    ff test sim [scenario ...]    build both maps and play the simulation scenarios against them
    ff blobs add <map> <entry> <file>   list a new binary file (model, texture) of a map
    ff blobs upload               upload listed binary files the release store lacks (maintainers)
    ff e2e build|run|check <map> <scenario>   an e2e scenario: build its test map / also play it on the test
                                  client and judge it / judge the last run (tests/e2e/README.md)
    ff e2e suite | ladder         every scenario, played and judged, then the ladder check / only the ladder check
                                  (suite --runs 799x:ffa solo:solo ... --no-probe: only these, without the probe)
    ff e2e probe | probe-build    the WC3 3.0 probe map: build, play and judge it / only build it
    ff pr fetch|check <N>         a contributor's pull request: copy it into a throwaway clone and list its changes /
                                  run ff check on it in an offline container (maintainers; the import-pr skill)
    ff objects fix-types <map>    store every object-data cell with its field's type (WC3 reads a wrong one as 0)
    ff hotkeys <map>              rewrite the map's hotkey list (projects/<map>/hotkeys.csv) after an intended change
    ff check                      every check a change passes before it is committed
    ff docker check               the same in a container (Linux or WSL with Docker; built locally from Dockerfile)
    ff release <version> [--releases F] [--pulls F ...] [--skin-owners F]   build every map with its release name (project.json `release`)
                                  into build/release/ and zip them, with the release notes (notes.md) and the maps' wiki
                                  bundles when the stock pack is available (Footmen_Frenzy_<v>-wiki.zip); --releases: the
                                  forge's release list, which numbers the maps that carry their own version; --pulls:
                                  its closed pull requests, whose descriptions make the changelog in the notes;
                                  --skin-owners: the league's list of who owns the shop's skins
    ff wiki <map>|all             build the map(s) and write their wiki bundles for the league website into build/wiki/
    ff wiki stock-pack <game>     list a new stock pack (the game's data the wiki needs) from a local WC3 2.0.4 install
"""
from __future__ import annotations

import argparse
import dataclasses
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import blobs  # noqa: E402
import changelog  # noqa: E402
import docs  # noqa: E402
import e2e  # noqa: E402
import hotkeys  # noqa: E402
import item_targets  # noqa: E402
import commit_lint  # noqa: E402
import objecttypes  # noqa: E402
import pr  # noqa: E402
import releases  # noqa: E402
import skill_keys  # noqa: E402
import toolchain  # noqa: E402
import whats_new  # noqa: E402
from build import Branding, BuildError, build, variant_script  # noqa: E402
from install import install, maps_folder  # noqa: E402
from repo import BUILD, ROOT, project, projects, setting  # noqa: E402
from wiki import export as wiki  # noqa: E402


def doctor() -> int:
    """Lists the programs the commands need and whether each was found."""
    checks = [('Git', True, lambda: shutil.which('git') or fail('install Git')),
              ('.NET SDK', True, lambda: toolchain.dotnet()[0]),
              ('pjass', True, toolchain.pjass),
              ('Lua 5.3', True, toolchain.lua),
              ('Warcraft III maps folder (for ff install)', False, lambda: str(maps_folder())),
              ('openpyxl (for the workbook tests: pip install openpyxl)', False, lambda: __import__('openpyxl').__version__)]
    missing = 0
    for label, required, find in checks:
        try:
            print(f'  ok       {label}: {find()}')
        except Exception as error:  # every failure is reported, none stops the list
            missing += required
            print(f'  {"missing " if required else "optional"} {label}: {error}')
    return 1 if missing else 0


def fail(message: str):
    """Raises the message as a missing-tool error (for doctor's one-line checks)."""
    raise toolchain.MissingTool(message)


def setup() -> int:
    """Installs pjass and Lua into .tools/, makes the skills visible to Claude Code and turns on the pre-commit and
    pre-push checks."""
    for install_one in (toolchain.setup_pjass, toolchain.setup_lua):
        print(install_one())
    print(link_skills())
    subprocess.run(['git', 'config', 'core.hooksPath', '.githooks'], cwd=ROOT, check=True)
    print('pre-commit and pre-push checks: on')
    return doctor()


def link_skills() -> str:
    """Claude Code reads skills from .claude/skills, every other tool from .agents/skills: a link where the system
    allows one, else a copy (run ff setup again after changing a skill)."""
    target, link = ROOT / '.agents' / 'skills', ROOT / '.claude' / 'skills'
    link.parent.mkdir(exist_ok=True)
    if link.is_symlink() or link.is_file():
        link.unlink()
    elif link.is_dir():
        shutil.rmtree(link)
    try:
        link.symlink_to(Path('..') / '.agents' / 'skills', target_is_directory=True)
        return 'skills: .claude/skills links to .agents/skills'
    except OSError:
        shutil.copytree(target, link)
        return 'skills: copied to .claude/skills (no links on this system: run ff setup again after changing a skill)'


# Map variants the simulation plays too: a map built with some settings changed. Their scenarios are named
# <variant>_*.lua; 799x-hotkeys also plays every 799x_settings_*.lua (tests/simulation/run.py).
SIM_VARIANTS = {'799x-pertav': ('799x', {'taverns': {'per_player': True}}),
                '799x-nopool': ('799x', {'pooling': {'pub_open_s': -1}}),
                '799x-guardian': ('799x', {'heroes': {'guardian': True}}),
                '799x-nomenu': ('799x', {'menu': {'settings': False}}),
                '799x-oldend': ('799x', {'end_screen': {'on': False}}),
                '799x-hotkeys': ('799x', {'menu': {'pages': {'hotkeys': True}}})}


def _build_projects_parallel(items: list[tuple[str, object, str]]) -> dict[str, Exception | None]:
    """Builds multiple map projects in parallel after pre-building tools/runner once."""
    toolchain.dotnet_tool_dll('tools/runner')

    def _one(item):
        name, proj, filename = item
        try:
            build(proj, filename)
            return name, None
        except (BuildError, toolchain.MissingTool, RuntimeError) as error:
            return name, error

    with ThreadPoolExecutor(max_workers=max(1, len(items))) as pool:
        return dict(pool.map(_one, items))


def simulate(scenarios: list[str] | None = None, build_maps: bool = True) -> int:
    """Plays the simulation scenarios against both maps' built scripts, then checks the files they wrote against
    efl-bot's parser (skipped without an efl-bot checkout)."""
    sim = BUILD / 'simulation'
    lua_dir, out = sim / 'lua', sim / 'out'
    shutil.rmtree(sim, ignore_errors=True)
    lua_dir.mkdir(parents=True)
    pairs = [str(ROOT / 'data' / 'common.j'), str(lua_dir / 'common.lua'), str(ROOT / 'data' / 'Blizzard.j'), str(lua_dir / 'Blizzard.lua')]
    all_projects = projects()
    if build_maps:
        errors = _build_projects_parallel([(name, proj, f'{name}-sim.w3x') for name, proj in all_projects.items()])
        for name, error in errors.items():
            if error is not None:
                print(error)
                return 1
    for name in all_projects:
        pairs += [str(BUILD / name / 'war3map.j'), str(lua_dir / f'{name}.lua')]
    for variant, (base, settings) in SIM_VARIANTS.items():
        script = variant_script(project(base), BUILD / base / 'war3map.j', BUILD / variant, settings)
        pairs += [str(script), str(lua_dir / f'{variant}.lua')]
    if toolchain.run_dotnet_tool('tools/runner', ['jass-to-lua', *pairs]) != 0:
        print('could not turn the map scripts into Lua')
        return 1
    sys.path.insert(0, str(ROOT))
    from tests.simulation.run import run  # noqa: E402 (the tests are a package of the repository)
    chosen = [ROOT / 'tests' / 'simulation' / 'scenarios' / f'{s}.lua' for s in scenarios] if scenarios else None
    summary = run(lua_dir, out, toolchain.lua(), chosen)
    contract = subprocess.run([sys.executable, '-m', 'tests.simulation.contract', str(out)], cwd=ROOT, env=test_environment())
    return 1 if summary.broken or contract.returncode != 0 else 0


def check() -> int:
    """Runs every check: commit lint, shared code, tool tests, a full build of every map, the wiki export and the
    simulation."""
    failed = []
    print('== commit lint')
    found = commit_lint.scan(commit_lint.tracked_and_staged())
    print('\n'.join(found) if found else 'none found')
    if found:
        failed.append('commit lint')
    print('== object data types')
    for name, proj in projects().items():
        wrong = objecttypes.mismatches(proj.objects)
        for path, number, field, stored, want in wrong[:20]:
            print(f'{path.relative_to(ROOT)}:{number}: {field} is stored as {stored}, Warcraft III reads it as {want}')
        if wrong:
            print(f'{name}: {len(wrong)} cell(s) with the wrong type (WC3 3.0 reads them as 0): ff objects fix-types {name}')
            failed.append(f'object data types {name}')
        else:
            print(f'{name}: every cell has its field\'s type')
    print('== hotkeys')
    for name, proj in projects().items():
        changed = hotkeys.differences(proj)
        if changed:
            print(f'{name}: the hotkeys differ from projects/{name}/hotkeys.csv (`ff hotkeys {name}` after an intended change):')
            print('\n'.join(changed[:40]) + (f'\n... {len(changed) - 40} more' if len(changed) > 40 else ''))
            failed.append(f'hotkeys {name}')
        else:
            print(f'{name}: as listed')
    print('== requirements docs')
    reqs, doc_errors = docs.check()
    if doc_errors:
        print('\n'.join(doc_errors))
        failed.append('requirements docs')
    else:
        print(docs.summary(reqs))
    for label, command in [('shared code', [sys.executable, str(ROOT / 'tools' / 'shared_code.py'), 'check']),
                           ('tool tests', [sys.executable, '-m', 'unittest', 'discover', '-s', 'tests', '-t', '.'])]:
        print(f'== {label}')
        if subprocess.run(command, cwd=ROOT, env=test_environment()).returncode != 0:
            failed.append(label)
    all_projects = projects()
    print('== build ' + ', '.join(all_projects))
    try:
        build_errors = _build_projects_parallel([(name, proj, f'{name}-check.w3x') for name, proj in all_projects.items()])
    except (toolchain.MissingTool, RuntimeError) as error:
        print(error)
        build_errors = {name: error for name in all_projects}
    for name, error in build_errors.items():
        if error is not None:
            print(f'{name}: {error}')
            failed.append(f'build {name}')
    if not any(f.startswith('build') for f in failed):
        print('== wiki')
        if not check_wiki():
            failed.append('wiki')
        print('== simulation')
        if simulate(build_maps=False) != 0:
            failed.append('simulation')
    print('all checks passed' if not failed else 'FAILED: ' + ', '.join(failed))
    return 1 if failed else 0


def check_wiki() -> bool:
    """Exports the wiki bundles of the maps `ff check` built (into build/wiki-check/); skipped without the stock
    pack or Pillow. The export also knows every hero's skill keys and the items that need a target, so the map's two
    lists of them are compared with it. Returns False when an export fails or a list is wrong."""
    if not wiki.has_pillow():
        print('skipped: needs Pillow')
        return True
    try:
        pack = wiki.stock_pack()
        if pack is None:
            print('skipped: needs the stock pack (release store, maintainers)')
            return True
        wrong = []
        for name, proj in projects().items():
            wiki.export(proj, BUILD / name / f'{name}-check.w3x', pack, BUILD / 'wiki-check')
            others = skill_keys.listed(proj.addons)
            if others:
                catalog = json.loads((BUILD / 'wiki-check' / f'{name}.json').read_text(encoding='utf-8'))
                wrong += skill_keys.mismatches(skill_keys.heroes(catalog), others)
                wrong += item_targets.mismatches(item_targets.aimed(catalog), item_targets.listed(proj.addons))
    except (ValueError, RuntimeError, OSError) as error:
        print(error)
        return False
    print('\n'.join(wrong) if wrong else "hero skill keys and items with a target: as in the map's data")
    return not wrong


DOCKER_IMAGE = 'footmen-frenzy-check'


def docker(command: list[str]) -> int:
    """Builds the image of Dockerfile locally and runs `ff <command>` in it, with the repository mounted and the
    caller's user, so every file it writes belongs to them. NuGet packages are kept in .tools/nuget."""
    if not shutil.which('docker'):
        raise toolchain.MissingTool('Docker is missing: install Docker (Linux) or Docker Desktop with WSL')
    with (ROOT / 'Dockerfile').open('rb') as dockerfile:
        if subprocess.run(['docker', 'build', '-q', '-t', DOCKER_IMAGE, '-'], stdin=dockerfile).returncode != 0:
            return 1
    user = ['--user', f'{os.getuid()}:{os.getgid()}'] if hasattr(os, 'getuid') else []
    # A git worktree's .git points to its main clone: mount that at the same path so git works inside.
    common = subprocess.run(['git', 'rev-parse', '--path-format=absolute', '--git-common-dir'], cwd=ROOT,
                            capture_output=True, text=True).stdout.strip()
    mounts = ['-v', f'{common}:{common}'] if common and not Path(common).is_relative_to(ROOT) else []
    return subprocess.run(['docker', 'run', '--rm', *user, '-v', f'{ROOT}:/repo', *mounts, '-w', '/repo',
                           '-e', 'NUGET_PACKAGES=/repo/.tools/nuget', DOCKER_IMAGE,
                           'python3', 'tools/ff', *command]).returncode


RELEASE_NOTES = ROOT / 'docs' / 'release-notes'


def release(version: str, releases_file: Path | None = None, pull_files: list[Path] | None = None,
            skin_owners: Path | None = None) -> Path:
    """Builds every map with its release name for `version` and zips them into build/release/, with the release
    notes (build/release/notes.md) and, when the stock pack is available, the wiki bundles; returns the zip.

    Args:
        version: The release's version, which is also its tag; the version of every map not numbered on its own.
        releases_file: The forge's release list (GET /releases) as JSON, for the previous release's manifest; without
            it, maps numbered on their own start at rebuild 1.
        pull_files: The forge's closed pull requests (GET /pulls) as JSON, a file per page, for the changelog; without
            them or the release list, the notes have none.
        skin_owners: The league's list of skin owners (GET /skin_owners) as JSON, for the maps with a skin shop;
            without it, they get the project's own list, which is for test maps.
    """
    if not re.fullmatch(r'[0-9A-Za-z][0-9A-Za-z._-]*', version):
        raise RuntimeError(f'not a version: "{version}" (letters, digits, . _ -)')
    try:
        whats_new.check_version(RELEASE_NOTES, version)
    except ValueError as error:
        raise RuntimeError(str(error)) from error
    published = json.loads(releases_file.read_text(encoding='utf-8')) if releases_file else []
    previous = releases.previous_manifest(published, version)
    changes = release_changes(version, published, pull_files or [])
    folder = BUILD / 'release'
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    released, built = {}, []
    for name, proj in projects().items():
        if proj.skin_owners.is_file():
            proj = dataclasses.replace(proj, league_owners=skin_owners)
            print(f'{name}: skin owners from ' + ("the league's list" if skin_owners else 'the repository (a test list)'))
        released[name] = release_map(proj, version, previous.get('maps', {}).get(name, {}))
        built.append(build(proj, released[name].file, title=released[name].title, branding=Branding(
            proj.release.names(released[name].version, name)[2], proj.release.credits_line(), proj.release.author,
            proj.release.upkeep(released[name].version))))
        shutil.copy2(built[-1], folder / built[-1].name)
    archive = folder / f'Footmen_Frenzy_{version}.zip'
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
        for path in built:
            z.write(folder / path.name, path.name)
    print(f'release {version}: ' + ', '.join(p.name for p in built) + f' -> {archive}')
    text_file = RELEASE_NOTES / f'{version}.md'
    curated = text_file.read_text(encoding='utf-8').strip() if text_file.is_file() else ''
    if re.search(r'^###\s+Changes\s+since\b', curated, re.M | re.I):
        text = curated
    else:
        text = '\n\n'.join(part for part in (curated, changes) if part)
    (folder / 'notes.md').write_text(releases.notes(version, archive.name, released, text), encoding='utf-8')
    pack = wiki.stock_pack()
    if pack is None:
        print('no wiki bundles: the stock pack is in the release store only (blob_url in ff.local.json)')
    else:
        entries = [wiki.export(proj, path, pack) for proj, path in zip(projects().values(), built)]
        wiki.write_index(entries)
        print(f'wiki -> {wiki.release_zip(entries, folder / f"Footmen_Frenzy_{version}-wiki.zip")}')
    return archive


def release_changes(version: str, published: list[dict], pull_files: list[Path]) -> str:
    """The changelog of a release from its pull requests; prints the lines it leaves out."""
    pulls = [pull for path in pull_files for pull in json.loads(path.read_text(encoding='utf-8'))]
    text, left_out = changelog.changelog(pulls, published, version)
    for line in left_out:
        print(f'not in the changelog (no "{changelog.PATTERN}"): {line}')
    return text


def release_map(proj, version: str, previous: dict) -> releases.ReleasedMap:
    """The version, names and fingerprint of one map in a release; a map numbered on its own is built once with the
    placeholder version first, to see whether it changed since the previous release."""
    map_version = version
    fingerprint = ''
    if proj.release.own_version:
        file, title, loading = proj.release.names(releases.PLACEHOLDER, proj.name)
        placeholder = build(proj, file, out=BUILD / 'release-fingerprint' / proj.name, title=title,
                            branding=Branding(loading, proj.release.credits_line(), proj.release.author,
                                              proj.release.upkeep(releases.PLACEHOLDER)))
        fingerprint = releases.fingerprint(placeholder)
        map_version = releases.own_version(proj.release.own_version, previous.get('version', ''),
                                             fingerprint != previous.get('fingerprint'))
    file, title, _ = proj.release.names(map_version, proj.name)
    return releases.ReleasedMap(map_version, file, title, proj.release.author, fingerprint, proj.release.contributors)


def wiki_command(args) -> int:
    """ff wiki <map>|all | ff wiki stock-pack <game>."""
    if args.target == 'stock-pack':
        if not args.game:
            raise RuntimeError('usage: ff wiki stock-pack <Warcraft III 2.0.4 install folder>')
        print(f'listed {wiki.new_pack(args.game.expanduser())} in data/wiki_stock.json (ff blobs upload publishes it)')
        return 0
    pack = wiki.stock_pack()
    if pack is None:
        raise RuntimeError('the wiki needs the stock pack, which only the release store has (blob_url in ff.local.json)')
    chosen = projects() if args.target == 'all' else {args.target: project(args.target)}
    entries = [wiki.export(proj, build(proj, f'{name}-dev.w3x'), pack) for name, proj in chosen.items()]
    print(f'wrote {wiki.write_index(entries)}')
    return 0


def e2e_command(args) -> int:
    """Runs `ff e2e <action> [map scenario]`; returns the exit code."""
    if args.action == 'suite':
        return e2e.suite(tuple(args.runs) if args.runs else e2e.SUITE, with_probe=not args.no_probe)
    if args.action == 'ladder':
        return e2e.ladder()
    if args.action == 'probe':
        return e2e.probe()
    if args.action == 'probe-build':
        print(f'built {e2e.build_probe(project("799x"))}')
        return 0
    if not args.map or not args.scenario:
        fail(f'ff e2e {args.action} needs a map and a scenario, e.g. ff e2e {args.action} 799x observer')
    if args.action == 'check':
        return e2e.judge(project(args.map), args.scenario)
    return e2e.scenario(args.map, args.scenario, only_build=args.action == 'build')


def blob_command(args) -> int:
    """ff blobs add <map> <entry> <file> | ff blobs upload."""
    if args.action == 'add':
        if not (args.map and args.entry and args.file):
            raise RuntimeError('usage: ff blobs add <map> <path inside the map> <file>')
        blob = blobs.add(project(args.map).binaries, args.entry, args.file)
        print(f'listed {args.entry} ({blob.size} bytes, {blob.sha256[:12]}) in projects/{args.map}/binaries.json')
        return 0
    listed = [blobs.Blob(b['sha256'], b['size']) for p in projects().values()
              for b in json.loads(p.binaries.read_text(encoding='utf-8')).values()]
    listed.append(wiki.listed_pack())
    done = blobs.upload([b for b in listed if b.path.is_file()])
    print(f'uploaded {len(done)} binary file(s) to the release store')
    return 0


def test_environment() -> dict:
    """The environment for the tests: the efl-bot checkout from `efl_bot` in ff.local.json (FF_EFL_BOT)."""
    env = dict(os.environ)
    bot = setting('efl_bot', 'FF_EFL_BOT')
    if bot:
        env['FF_EFL_BOT'] = str(Path(bot).expanduser())
    return env


def main(argv: list[str] | None = None) -> int:
    """Runs a command; returns the exit code."""
    parser = argparse.ArgumentParser(prog='ff', description=__doc__.split('\n\n')[0])
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('doctor', help='what is installed, what is missing')
    commands.add_parser('setup', help='install pjass and Lua, turn on the pre-commit and pre-push checks')
    for name, text in (('build', 'build a map'), ('install', 'build a map and put it into the Warcraft III Tests folder')):
        p = commands.add_parser(name, help=text)
        p.add_argument('map', choices=list(projects()))
        p.add_argument('--name', help='file name of the map, ending in .w3x (default: TEST_Footmen_Frenzy_<x.y.z>_<hash>.w3x)')
    p = commands.add_parser('blobs', help='binary files of a map (models, textures, sounds)')
    p.add_argument('action', choices=['add', 'upload'])
    p.add_argument('map', nargs='?', choices=list(projects()))
    p.add_argument('entry', nargs='?', help='add: the path inside the map, e.g. war3mapImported/Hero.mdx')
    p.add_argument('file', nargs='?', type=Path, help='add: the file on disk')
    p = commands.add_parser('release', help='build every map with its release name and zip them')
    p.add_argument('version')
    p.add_argument('--releases', type=Path, help="the forge's release list (GET /releases) as JSON, for the previous "
                                                 "release's map versions")
    p.add_argument('--pulls', type=Path, nargs='+', help="the forge's closed pull requests (GET /pulls) as JSON, for the "
                                                         "changelog")
    p.add_argument('--skin-owners', type=Path, help="the league's list of skin owners (GET /skin_owners) as JSON")
    p = commands.add_parser('docker', help='run an ff command in a container built from Dockerfile')
    p.add_argument('rest', nargs=argparse.REMAINDER, help='the ff command, e.g. check')
    p = commands.add_parser('test', help='run a test suite')
    p.add_argument('suite', choices=['sim'])
    p.add_argument('scenarios', nargs='*', help='scenario names (default: all)')
    p = commands.add_parser('e2e', help='the real-client e2e suite (tests/e2e/README.md)')
    p.add_argument('action', choices=['build', 'run', 'check', 'suite', 'ladder', 'probe', 'probe-build'])
    p.add_argument('map', nargs='?', choices=list(projects()))
    p.add_argument('scenario', nargs='?')
    p.add_argument('--runs', nargs='+', metavar='MAP:SCENARIO', help='suite: only these runs (default: all)')
    p.add_argument('--no-probe', action='store_true', help='suite: without the probe map')
    p = commands.add_parser('pr', help="a contributor's pull request, safely (maintainers; the import-pr skill)")
    p.add_argument('action', choices=['fetch', 'check', 'land'])
    p.add_argument('number', type=int)
    p.add_argument('--merge', action='store_true', help='land: rebase-merge the Gitea PR and trigger the push mirror')
    p = commands.add_parser('objects', help="a map's object data (objects/*.txt)")
    p.add_argument('action', choices=['fix-types'])
    p.add_argument('map', choices=list(projects()))
    p = commands.add_parser('hotkeys', help="rewrite a map's hotkey list after an intended change")
    p.add_argument('map', choices=list(projects()))
    p = commands.add_parser('wiki', help='the wiki bundles of the maps, for the league website')
    p.add_argument('target', choices=[*projects(), 'all', 'stock-pack'])
    p.add_argument('game', nargs='?', type=Path, help='stock-pack: the Warcraft III 2.0.4 install folder')
    p = commands.add_parser('docs', help='Sphinx requirements documentation (check traceability or build HTML)')
    p.add_argument('action', choices=['check', 'build'])
    commands.add_parser('check', help='every check a change passes before it is committed')
    args = parser.parse_args(argv)
    try:
        if args.command == 'doctor':
            return doctor()
        if args.command == 'setup':
            return setup()
        if args.command == 'check':
            return check()
        if args.command == 'test':
            return simulate(args.scenarios)
        if args.command == 'blobs':
            return blob_command(args)
        if args.command == 'docker':
            return docker(args.rest or ['check'])
        if args.command == 'e2e':
            return e2e_command(args)
        if args.command == 'pr':
            if args.action == 'fetch':
                changed = pr.fetch(args.number)
                print(f'pull request {args.number} -> {pr.folder(args.number)} (nothing of it was run)')
                for line in changed:
                    print(('RISKY  ' if pr.is_risky(line.split(chr(9))[-1]) else '       ') + line)
                return 0
            if args.action == 'land':
                result = pr.land(args.number, merge=args.merge)
                print(f'rebased HEAD: {result["sha"][:10]}')
                print(f'Gitea PR: {result["gitea_pr"]}')
                if result['updated_github_branch']:
                    print('GitHub PR branch updated (GitHub will auto-mark Merged on mirror push)')
                else:
                    print('GitHub PR branch not updated (set GH_TOKEN or enable maintainer edits to auto-mark Merged)')
                if result['merged']:
                    print('Rebase-merged on Gitea and triggered push mirror sync')
                return 0
            return pr.check(args.number)
        if args.command == 'objects':
            print(f'fixed {objecttypes.fix(project(args.map).objects)} cell type(s) in projects/{args.map}/objects')
            return 0
        if args.command == 'hotkeys':
            print(f'wrote {hotkeys.write(project(args.map))}')
            return 0
        if args.command == 'wiki':
            return wiki_command(args)
        if args.command == 'docs':
            reqs, doc_errors = docs.check()
            if doc_errors:
                print('\n'.join(doc_errors), file=sys.stderr)
                return 1
            print(docs.summary(reqs))
            if args.action == 'build':
                return docs.build_html()
            return 0
        if args.command == 'release':
            release(args.version, args.releases, args.pulls, args.skin_owners)
            return 0
        proj = project(args.map)
        if args.name:
            built = build(proj, args.name)
        else:
            file, title = releases.playtest_names(proj, releases.base_version_from_git(ROOT), releases.short_git_hash(ROOT))
            built = build(proj, file, title=title)
        print(f'built {built}')
        if args.command == 'install':
            print(f'installed {install(built, proj.family, maps_folder())}')
        return 0
    except (BuildError, toolchain.MissingTool, RuntimeError, KeyError) as error:
        print(f'ff: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
