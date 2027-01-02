"""Builds a playable map from a project: shared code assembled, files packed, Warcraft III 3.0 fixes applied, checked.

Steps, all under build/<map>/:
1. the starting map is projects/<map>/base.w3x; the binary files that differ from it are downloaded by checksum
   (tools/ff/blobs.py);
2. the map script is assembled from src/war3map.j and shared/ (tools/shared_code.py), and the object data is turned
   from text (objects/) into the map's binary files (runner `objects to-binary`);
3. the runner packs the starting map with those sources and binaries.json (`pack`);
4. the runner injects the league addons (league/ for every map, projects/<map>/addons/ for this one, with its anchor
   hooks and stubbed functions), applies the level fill, the map fixes (data/object_overrides.csv), the 3.0 file-name
   fix and the map name, then verifies the result (`verify-map`);
5. every file of the project is looked up in the built map the way the game does (tools/ff/lookup.py);
6. pjass checks the final script.
"""
from __future__ import annotations

import dataclasses
import re
import shutil
import subprocess
import sys
from pathlib import Path

import blobs
import json
import lookup
import releases
import info_texts
import skin_owners
import toolchain
import whats_new
from repo import BUILD, ROOT, Project

sys.path.insert(0, str(ROOT / 'tools'))
from shared_code import assemble  # noqa: E402

OVERRIDES = ROOT / 'data' / 'object_overrides.csv'
LEAGUE = ROOT / 'league'
RELEASE_NOTES = ROOT / 'docs' / 'release-notes'


class BuildError(RuntimeError):
    """A build step failed; the message says which and why."""


@dataclasses.dataclass(frozen=True)
class TestParts:
    """What a test build (an e2e scenario) uses instead of the release's addons, and adds.

    Attributes:
        league: The league addons to inject (a staged copy of league/ with the test client on the bot list).
        map_addons: The map addons to inject (the map's own, the e2e core and the scenario's), staged.
        overrides: Object-data changes applied after data/object_overrides.csv (the e2e core's, the scenario's).
        slots: Which participant slots are computers (`computer:1-11`, the runner's FF_SLOT_CONTROLLERS).
        stub_functions: Functions switched off instead of the project's own (the probe switches off the map's triggers).
        anchors: Whether the project's anchor hooks go in.
        objects: Replacement objects/ folder for the test build (e.g. zeroed stock delays for the shops scenario).
    """
    league: Path
    map_addons: Path
    overrides: tuple[Path, ...] = ()
    slots: str = ''
    stub_functions: tuple[str, ...] | None = None
    anchors: bool = True
    objects: Path | None = None


@dataclasses.dataclass(frozen=True)
class Branding:
    """What a release build stamps into the map (war3map.wts) and the release gate checks.

    Attributes:
        loading_title: The loading-screen title; empty = the map's own.
        credits: A line appended to the in-game Credits quest; empty = none.
        author: The author the map must name (checked only); empty = not checked.
        upkeep_label: The top-right HUD upkeep label; empty = stamped with the short git commit hash.
    """
    loading_title: str = ''
    credits: str = ''
    author: str = ''
    upkeep_label: str = ''


def build(project: Project, name: str, out: Path | None = None, settings: dict | None = None,
          test: TestParts | None = None, title: str | None = None, branding: Branding | None = None) -> Path:
    """Builds `project` into build/<map>/<name>.

    Args:
        project: The map project.
        name: The map's file name, ending in .w3x; without the extension it is also the in-game map name.
        out: Another build folder (a variant of the map, e.g. for tests).
        settings: Settings that replace the project's own, key by key (e.g. {"taverns": {"per_player": True}}).
        test: The parts of a test build. Such a map is never released: the release gate (`verify-map`, which rejects
            test code) is left out.
        title: The in-game map name, when it is not the file name without its extension.
        branding: The loading title, credits line and author of a release build.

    Returns:
        The built map.

    Raises:
        BuildError: A step failed.
    """
    if not name.lower().endswith('.w3x') or Path(name).name != name:
        raise BuildError(f'the map name must be a file name ending in .w3x, not "{name}"')
    title = title or name[:-4]
    if settings:
        project = dataclasses.replace(project, settings=merged(project.settings, settings))
    out = out or BUILD / project.name
    out.mkdir(parents=True, exist_ok=True)

    start = project.base
    if not start.is_file():
        raise BuildError(f'{start.relative_to(ROOT)} is missing: the starting map is part of the repository')
    script = out / 'assembled.j'
    script.write_bytes(assemble((project.src / 'war3map.j').read_bytes()))

    sources = stage_sources(project, out / 'sources', test.objects if test else None)
    packed = out / 'packed.w3x'
    pack(project, sources, start, script, packed, out / 'missing.txt')

    finished = out / name
    anchors = project.addons / 'anchors.txt'
    if test and not test.anchors:
        anchors = out / 'no-anchors.txt'
    stubs = test.stub_functions if test and test.stub_functions is not None else project.stub_functions
    if test:
        map_addons = test.map_addons
        add_settings(project, map_addons)
    else:
        map_addons = stage_map_addons(project, out / 'addons')
    overrides = ';'.join(str(p) for p in (OVERRIDES, *(test.overrides if test else ())))
    environment = {
        'FF_JASS_ADDONS': str(test.league if test else LEAGUE), 'FF_JASS_MAP_ADDONS': str(map_addons) if map_addons else '',
        'FF_JASS_ANCHORS': str(anchors) if anchors.is_file() else '', 'FF_JASS_STUB_FUNCS': ','.join(stubs),
        'FF_BASEMAP': str(packed), 'FF_OUTPUT': str(out), 'FF_OUTPUT_MAP': name,
        'FF_OBJECT_OVERRIDES': overrides, 'FF_MAP_NAME': title}
    branding = branding or Branding()
    upkeep_label = branding.upkeep_label or project.release.upkeep(releases.short_git_hash(ROOT))
    if branding.loading_title:
        environment['FF_LOADING_TITLE'] = branding.loading_title
    if branding.credits:
        environment['FF_CREDITS_LINE'] = branding.credits
    if upkeep_label:
        environment['FF_UPKEEP_LABEL'] = upkeep_label
    if test and test.slots:
        environment['FF_SLOT_CONTROLLERS'] = test.slots
    step('add the league addons and the 3.0 fixes', toolchain.run_dotnet_tool('tools/runner', [], environment))
    if test:
        check_reachable(project, finished)
        check_script(out / 'war3map.j')
        return finished
    verify = ['verify-map', str(finished), '--name', title, '--overrides', str(OVERRIDES),
              '--funcs', ','.join(entry_points(project))]
    for option, value in (('--author', branding.author), ('--loading-title', branding.loading_title),
                          ('--credits', branding.credits), ('--upkeep-label', upkeep_label),
                          ('--imports', ','.join(addon_imports(project)))):
        if value:
            verify += [option, value]
    if anchors.is_file():
        verify += ['--anchors', str(anchors)]
    if project.stub_functions:
        verify += ['--stubs', ','.join(project.stub_functions)]
    step('verify the built map', toolchain.run_dotnet_tool('tools/runner', verify))
    check_reachable(project, finished)
    check_script(out / 'war3map.j')
    return finished


def entry_points(project: Project) -> list[str]:
    """The addon functions a built map must define: the league systems FF_Init starts (league/90-init.j), the early
    init and the map addons' FF_MapInit, when they exist."""
    started = re.findall(r'^\s*call (FF_\w+_Init)\(\)', (LEAGUE / '90-init.j').read_text(encoding='utf-8'), re.M)
    sources = [p.read_text(encoding='utf-8') for p in LEAGUE.glob('*.j')]
    own = [p.read_text(encoding='utf-8') for p in project.addons.glob('*.j')] if project.addons.is_dir() else []
    optional = [f for f, texts in (('FF_EarlyInit', sources), ('FF_MapInit', own))
                if any(re.search(rf'^function {f} takes', t, re.M) for t in texts)]
    return started + optional


def addon_imports(project: Project) -> list[str]:
    """The archive entries the map addons add (projects/<map>/addons/imports/<path>), as the game names them."""
    folder = project.addons / 'imports'
    return sorted(str(p.relative_to(folder)).replace('/', '\\') for p in folder.rglob('*') if p.is_file())


def merged(base: dict, changes: dict) -> dict:
    """`base` with `changes` laid over it, nested dictionaries key by key."""
    result = dict(base)
    for key, value in changes.items():
        result[key] = merged(result.get(key, {}), value) if isinstance(value, dict) else value
    return result


def stage_sources(project: Project, folder: Path, objects: Path | None = None) -> Path:
    """Copies src/ into `folder` and adds the object-data files made from objects/; returns `folder`."""
    shutil.rmtree(folder, ignore_errors=True)
    shutil.copytree(project.src, folder)
    obj_dir = objects or project.objects
    if obj_dir.is_dir():
        step('turn the object data into the map\'s files', toolchain.run_dotnet_tool(
            'tools/runner', ['objects', 'to-binary', str(obj_dir), str(folder)]))
    return folder


def stage_map_addons(project: Project, folder: Path) -> Path | None:
    """Copies the map's own addons into `folder` and adds the settings addon; returns None when there is neither."""
    shutil.rmtree(folder, ignore_errors=True)
    if not project.addons.is_dir() and not project.settings:
        return None
    if project.addons.is_dir():
        shutil.copytree(project.addons, folder, ignore=shutil.ignore_patterns('anchors.txt'))
    folder.mkdir(parents=True, exist_ok=True)
    add_settings(project, folder)
    return folder


def add_settings(project: Project, folder: Path) -> None:
    """Writes the addons the build makes itself (`generated_addons`) into a map-addon folder."""
    for name, text in generated_addons(project).items():
        (folder / name).write_text(text, encoding='utf-8', newline='\n')


def generated_addons(project: Project) -> dict[str, str]:
    """File name -> text of the addons the build makes: the project's settings as constants (05-settings.j), and the
    texts of the info pages (06-whats-new.j, 08-info-pages.j) for a map with the Settings window, and who owns the
    skins of the shop (07-skin-owners.j) for a map with a list of owners.

    Raises:
        BuildError: The newest release notes have no changes for this map, or the list of skin owners can't be used.
    """
    addons = {'05-settings.j': settings_addon(project)} if project.settings else {}
    if 'menu' in project.settings:
        try:
            addons['06-whats-new.j'] = whats_new.addon(whats_new.newest_notes(RELEASE_NOTES), project.family)
        except ValueError as error:
            raise BuildError(str(error)) from error
        addons[info_texts.ADDON] = info_texts.addon(project)
    if project.skin_owners.is_file():
        try:
            owners = skin_owners.read(project.skin_owners, skin_owners.groups(project.addons))
        except ValueError as error:
            raise BuildError(str(error)) from error
        addons[skin_owners.ADDON] = skin_owners.addon(owners)
    return addons


def settings_lines(settings: dict) -> dict[str, str]:
    """Maps each setting's JASS constant name to its full declaration line."""
    lines: dict[str, str] = {}

    def walk(prefix: str, value) -> None:
        if isinstance(value, dict):
            for key, inner in value.items():
                walk(f'{prefix}_{key}'.upper(), inner)
        elif isinstance(value, bool):
            lines[prefix] = f'    constant boolean {prefix} = {"true" if value else "false"}'
        elif isinstance(value, int):
            lines[prefix] = f'    constant integer {prefix} = {value}'
        elif isinstance(value, float):
            lines[prefix] = f'    constant real {prefix} = {value}'
        else:
            text = str(value).replace('\\', '\\\\').replace('"', '\\"')
            lines[prefix] = f'    constant string {prefix} = "{text}"'

    walk('FF_CFG', settings)
    return lines


def settings_addon(project: Project) -> str:
    """The map's settings as JASS constants: {"pooling": {"pub_open_s": 230}} -> FF_CFG_POOLING_PUB_OPEN_S = 230."""
    return (f'// The settings of projects/{project.name}/project.json, written by ff build.\n'
            'globals\n' + '\n'.join(settings_lines(project.settings).values()) + '\nendglobals\n')


def variant_script(project: Project, base_script: Path, out: Path, settings: dict) -> Path:
    """Derives a settings-only variant's war3map.j from a built base map's war3map.j and checks it with pjass.

    Simulation variants only differ by FF_CFG_* constants, so substituting them avoids repacking a full .w3x archive.
    """
    base_lines = settings_lines(project.settings)
    new_lines = settings_lines(merged(project.settings, settings))
    changed = {name: new_lines[name] for name in new_lines if base_lines.get(name) != new_lines[name]}
    text = base_script.read_text(encoding='utf-8')
    for name, replacement in changed.items():
        if name not in base_lines:
            raise BuildError(f'variant setting {name} is not defined in {project.name} base settings')
        pattern = re.compile(rf'^[ \t]*{re.escape(base_lines[name].strip())}(?=\r?$)', re.M)
        text, count = pattern.subn(replacement, text)
        if count != 1:
            raise BuildError(f'expected 1 declaration of {name} in {base_script}, found {count}')
    out.mkdir(parents=True, exist_ok=True)
    target = out / 'war3map.j'
    target.write_text(text, encoding='utf-8')
    check_script(target)
    return target


def pack(project: Project, sources: Path, start: Path, script: Path, packed: Path, missing: Path) -> None:
    """Runs the runner's `pack`, downloading the binary files it reports missing and trying once more."""
    args = ['pack', str(start), str(sources), str(packed), '--script', str(script), '--binaries', str(project.binaries),
            '--blobs', str(blobs.CACHE), '--missing', str(missing)]
    if project.drop_entries:
        args += ['--drop', ','.join(project.drop_entries)]
    code = toolchain.run_dotnet_tool('tools/runner', args)
    if code == 3:
        needed = [blobs.Blob(sha, int(size)) for sha, size in (line.split() for line in missing.read_text().split('\n') if line)]
        blobs.fetch(needed)
        code = toolchain.run_dotnet_tool('tools/runner', args)
    step('pack the map', code)


def check_reachable(project: Project, map_file: Path) -> None:
    """Checks that the game finds every file of the project in the built map."""
    names = list(json.loads(project.binaries.read_text(encoding='utf-8')))
    names += [p.relative_to(project.src).as_posix() for p in project.src.rglob('*') if p.is_file()]
    names += [p.name.removesuffix('.txt') for p in project.objects.glob('*.txt')]
    lost = lookup.unreachable(map_file, names)
    if lost:
        raise BuildError('the game would not find these files in the built map: ' + ', '.join(lost[:10]))


def check_script(script: Path) -> None:
    """Checks a map script with pjass against data/common.j and data/Blizzard.j."""
    result = subprocess.run([toolchain.pjass(), str(ROOT / 'data' / 'common.j'), str(ROOT / 'data' / 'Blizzard.j'), str(script)],
                            capture_output=True, text=True)
    if result.returncode != 0:
        raise BuildError('pjass found problems in the map script:\n' + (result.stdout + result.stderr).strip())


def step(what: str, code: int) -> None:
    """Raises BuildError when a step's exit code is not 0."""
    if code != 0:
        raise BuildError(f'could not {what} (exit code {code}); the lines above say why')
