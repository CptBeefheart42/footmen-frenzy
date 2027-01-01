"""Tests of the ff command's building blocks (tools/ff) with real files.

Run with `python -m unittest discover -s tests` from the repository root.
"""
import contextlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
sys.path.insert(0, str(ROOT / 'tools'))

import blobs  # noqa: E402
import commit_lint  # noqa: E402
import build  # noqa: E402
import lookup  # noqa: E402
import releases  # noqa: E402
import shared_code  # noqa: E402
import toolchain  # noqa: E402
from install import install  # noqa: E402
from repo import ROOT as REPO, projects  # noqa: E402


class ProjectsTest(unittest.TestCase):
    """ff knows every map under projects/ and its starting map."""

    def test_both_maps_with_their_starting_map(self):
        found = projects()
        self.assertEqual(list(found), ['799x', 'solo'])
        self.assertEqual(found['799x'].family, '799X')
        self.assertEqual(found['solo'].family, 'Solo Foots')
        for project in found.values():
            self.assertTrue(project.start_name.endswith('.w3x'), project.name)
            # a map file starts with its own header or directly with the MPQ archive's
            self.assertIn(project.base.read_bytes()[:4], (b'HM3W', b'MPQ\x1a'), f'{project.name}: base.w3x is a map')


class BinariesTest(unittest.TestCase):
    """Binary files are listed by checksum and released; the starting maps are the only ones committed."""

    def test_every_listed_binary_has_a_checksum_and_size(self):
        for project in projects().values():
            listed = json.loads(project.binaries.read_text())
            self.assertGreater(len(listed), 1000, project.name)
            for name, blob in listed.items():
                self.assertRegex(blob['sha256'], '^[0-9a-f]{64}$', name)
                self.assertGreater(blob['size'], 0, name)
                self.assertFalse((project.src / name).exists(), f'{name} is both listed and in src/')
            object_files = {p.name.removesuffix('.txt') for p in project.objects.glob('*.txt')}
            self.assertEqual(len(object_files), 14, project.name)
            self.assertEqual(object_files & set(listed), set(), 'object data is text, never a listed binary')

    def test_the_starting_maps_are_the_only_binary_files(self):
        tracked = subprocess.run(['git', 'ls-files', '-z'], cwd=REPO, capture_output=True, check=True).stdout
        binary = []
        for name in filter(None, tracked.decode().split('\0')):
            data = (REPO / name).read_bytes()
            try:
                data.decode('utf-8')
            except UnicodeDecodeError:
                binary.append(name)
                continue
            if b'\0' in data:
                binary.append(name)
        starting_maps = sorted(str(p.base.relative_to(REPO)) for p in projects().values())
        self.assertEqual(sorted(binary), starting_maps, 'other binary files belong in a release, listed in binaries.json')

    def test_lfs_address_is_http(self):
        self.assertTrue(blobs.lfs_url().startswith(('https://', 'http://')))
        self.assertTrue(blobs.lfs_url().endswith('.git/info/lfs/objects/batch'))

    def test_lfs_address_of_every_remote_form(self):
        batch = 'https://example.org/team/maps.git/info/lfs/objects/batch'
        for remote in ('https://example.org/team/maps.git', 'https://example.org/team/maps',
                       'git@example.org:team/maps.git', 'ssh://git@example.org:222/team/maps.git',
                       'ssh://example.org/team/maps'):
            with self.subTest(remote=remote):
                self.assertEqual(blobs.lfs_url_for(remote), batch)


class LookupTest(unittest.TestCase):
    """The MPQ hashes match the format's published constants."""

    def test_table_keys(self):
        self.assertEqual(lookup.hash_string('(hash table)', 3), 0xC3AF3770)
        self.assertEqual(lookup.hash_string('(block table)', 3), 0xEC83B3A3)


class SettingsTest(unittest.TestCase):
    """project.json settings reach the map script as constants."""

    def test_799x_settings_become_constants(self):
        text = build.settings_addon(projects()['799x'])
        self.assertIn('constant integer FF_CFG_POOLING_PUB_OPEN_S = 230', text)
        self.assertIn('constant integer FF_CFG_POOLING_PUB_VOTED_OPEN_S = 230', text)
        self.assertIn('constant integer FF_CFG_POOLING_PRO_OPEN_S = 0', text)
        self.assertIn('constant boolean FF_CFG_HEROES_GUARDIAN = false', text)
        self.assertTrue(text.splitlines()[1] == 'globals' and text.rstrip().endswith('endglobals'))

    def test_every_setting_the_script_uses_is_set(self):
        for name, project in projects().items():
            script = shared_code.assemble((project.src / 'war3map.j').read_bytes()).decode('utf-8', errors='replace')
            used = set(re.findall(r'\bFF_CFG_\w+', script))
            defined = set(re.findall(r'constant \w+ (FF_CFG_\w+)', build.settings_addon(project)))
            with self.subTest(project=name):
                self.assertEqual(used - defined, set())

    def test_guardian_is_left_out_unless_switched_on(self):
        for name, project in projects().items():
            with self.subTest(project=name):
                self.assertIn('constant boolean FF_CFG_HEROES_GUARDIAN = false', build.settings_addon(project))

    def test_variant_script_substitutes_only_changed_settings(self):
        proj = projects()['799x']
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp) / 'base.j'
            base.write_text(build.settings_addon(proj), encoding='utf-8')
            out = Path(tmp) / 'variant'
            with unittest.mock.patch.object(build, 'check_script') as check:
                target = build.variant_script(proj, base, out, {'taverns': {'per_player': True}})
            check.assert_called_once_with(target)
            text = target.read_text(encoding='utf-8')
            self.assertIn('constant boolean FF_CFG_TAVERNS_PER_PLAYER = true', text)
            self.assertIn('constant integer FF_CFG_POOLING_PUB_OPEN_S = 230', text)
            with self.assertRaises(build.BuildError):
                build.variant_script(proj, base, out, {'unknown': {'flag': True}})


class ToolchainTest(unittest.TestCase):
    """dotnet_tool_dll builds a .NET tool once per process and reuses the compiled dll."""

    def test_dotnet_tool_dll_caches_after_first_build(self):
        with tempfile.TemporaryDirectory() as tmp:
            fake_root = Path(tmp)
            proj_dir = fake_root / 'tools' / 'demo'
            proj_dir.mkdir(parents=True)
            (proj_dir / 'Demo.csproj').write_text(
                '<Project><PropertyGroup><TargetFramework>net6.0</TargetFramework>'
                '<AssemblyName>DemoApp</AssemblyName></PropertyGroup></Project>',
                encoding='utf-8',
            )
            dll = proj_dir / 'bin' / 'Release' / 'net6.0' / 'DemoApp.dll'

            def fake_build(cmd, env=None):
                dll.parent.mkdir(parents=True, exist_ok=True)
                dll.write_bytes(b'dll')
                return subprocess.CompletedProcess(cmd, 0)

            with unittest.mock.patch.object(toolchain, 'ROOT', fake_root), \
                 unittest.mock.patch.dict(toolchain._BUILT_TOOLS, {}, clear=True), \
                 unittest.mock.patch.object(toolchain, 'dotnet', return_value=('dotnet', {})), \
                 unittest.mock.patch('subprocess.run', side_effect=fake_build) as mock_run:
                first = toolchain.dotnet_tool_dll('tools/demo')
                second = toolchain.dotnet_tool_dll('tools/demo')
                self.assertEqual(first, dll)
                self.assertEqual(second, dll)
                self.assertEqual(mock_run.call_count, 1)


class ReleaseTest(unittest.TestCase):
    """A release names and stamps its maps from project.json and numbers Solo on its own across releases."""

    def test_names_of_the_released_maps(self):
        found = projects()
        rc_file, rc_title, rc_loading = found['799x'].release.names('7.10.0-rc5', '799x')
        self.assertEqual(rc_file, 'Reforged_Footmen_Frenzy_v7.10.0-rc5.w3x')
        self.assertEqual(rc_loading, '')
        # -rc releases carry no TEST_ prefix or [TEST] tag, and strip cleanly for release notes
        self.assertNotIn('TEST', rc_file)
        self.assertNotIn('TEST', rc_title)
        self.assertEqual(releases.COLOUR.sub('', rc_title), 'Reforged Footmen 7.10.0-rc5')
        self.assertTrue(rc_title.startswith(releases.sort_prefix('7.10.0-rc5', category=0)))

        solo_file, solo_title, solo_loading = found['solo'].release.names('1.8-2', 'solo')
        self.assertEqual(solo_file, 'Footmen_Frenzy_Solo_v1.8-2.w3x')
        self.assertEqual(solo_loading, 'Footmen Frenzy Solo v1.8-2')
        self.assertEqual(releases.COLOUR.sub('', solo_title), 'Footmen Frenzy Solo v1.8-2')
        self.assertTrue(solo_title.startswith(releases.sort_prefix('1.8-2', category=1)))
        # the fleet tells the Solo map from the league map by "_solo_" in its file name
        self.assertIn('_solo_', found['solo'].release.names('1.8-1', 'solo')[0].lower())
        self.assertNotIn('_solo_', found['799x'].release.names('7.9.9X', '799x')[0].lower())

    def test_in_game_sort_puts_latest_version_on_top(self):
        found = projects()
        titles = [found['799x'].release.names(v, '799x')[1] for v in (
            '7.10.1', '7.10.0', '7.10.0-rc10', '7.10.0-rc5', '7.10.0-rc4', '7.10.0-rc1', '7.9.9',
        )]
        legacy = '|cffffcc00Reforged|r Footmen 7.10.0-rc4'
        # WC3 sorts ascending by raw title string -> newest must be smallest
        self.assertEqual(sorted([*titles, legacy]), [*titles, legacy])

        solo_titles = [found['solo'].release.names(v, 'solo')[1] for v in ('1.9-1', '1.8-10', '1.8-2', '1.8-1')]
        self.assertEqual(sorted(solo_titles), solo_titles)

        # Category priority: 799x releases < solo releases < 799x TEST_ < solo TEST_ < legacy |cffffcc00
        test_799x = releases.playtest_names(found['799x'], '7.10.0', '4b59fec')[1]
        test_solo = releases.playtest_names(found['solo'], '7.10.0', '4b59fec')[1]
        ordered = [titles[-1], solo_titles[-1], test_799x, test_solo, legacy]
        self.assertEqual(sorted(ordered), ordered)

    def test_playtest_names_use_test_prefix_and_git_hash(self):
        found = projects()
        file_799x, title_799x = releases.playtest_names(found['799x'], '7.10.0', '4b59fec')
        self.assertEqual(file_799x, 'TEST_Footmen_Frenzy_7.10.0_4b59fec.w3x')
        self.assertIn('[TEST]', title_799x)
        self.assertEqual(releases.COLOUR.sub('', title_799x), '[TEST] Reforged Footmen 7.10.0_4b59fec')

        file_solo, title_solo = releases.playtest_names(found['solo'], '7.10.0', '4b59fec')
        self.assertEqual(file_solo, 'TEST_Footmen_Frenzy_Solo_1.8_4b59fec.w3x')
        self.assertIn('_solo_', file_solo.lower())
        self.assertEqual(releases.COLOUR.sub('', title_solo), '[TEST] Footmen Frenzy Solo 1.8_4b59fec')

    def test_own_version_counts_rebuilds_of_one_base(self):
        self.assertEqual(releases.own_version('1.8', '', True), '1.8-1')
        self.assertEqual(releases.own_version('1.8', '1.8-3', True), '1.8-4')
        self.assertEqual(releases.own_version('1.8', '1.8-3', False), '1.8-3')
        self.assertEqual(releases.own_version('1.10', '1.8-3', False), '1.10-1')
        with self.assertRaises(ValueError):
            releases.own_version('1.8', '1.9-1', True)

    def test_notes_carry_the_manifest_the_next_release_reads(self):
        maps = {'799x': releases.ReleasedMap('7.9.9X-rc1', 'Reforged_Footmen_Frenzy_v7.9.9X-rc1.w3x',
                                             '|cffffcc00Reforged|r Footmen 7.9.9X-rc1', 'RJE',
                                             contributors='Alpha, Bravo'),
                'solo': releases.ReleasedMap('1.8-1', 'Footmen_Frenzy_Solo_v1.8-1.w3x', 'Footmen Frenzy Solo v1.8-1',
                                             'RJE', 'fpv1:ab')}
        body = releases.notes('7.9.9X-rc1', 'Footmen_Frenzy_7.9.9X-rc1.zip', maps, 'New heroes.\n')
        self.assertIn('| Reforged Footmen 7.9.9X-rc1 | 7.9.9X-rc1 | Reforged_Footmen_Frenzy_v7.9.9X-rc1.w3x | RJE |', body)
        self.assertEqual(body.count('Contributors to'), 1)
        self.assertIn('\nContributors to Reforged Footmen 7.9.9X-rc1: Alpha, Bravo\n', body)
        self.assertIn('New heroes.', body)
        listed = [{'tag_name': '7.9.9X-rc2', 'created_at': '2026-11-23T10:00:00Z', 'body': 'a rerun, no manifest'},
                  {'tag_name': '7.9.9X-rc1', 'created_at': '2026-11-22T10:00:00Z', 'body': body},
                  {'tag_name': '7.9.9X-rc0', 'created_at': '2026-11-21T10:00:00Z', 'draft': True, 'body': body}]
        previous = releases.previous_manifest(listed, '7.9.9X-rc2')
        self.assertEqual(previous['maps']['solo'], {'version': '1.8-1', 'file': 'Footmen_Frenzy_Solo_v1.8-1.w3x',
                                                    'title': 'Footmen Frenzy Solo v1.8-1', 'author': 'RJE',
                                                    'fingerprint': 'fpv1:ab', 'contributors': ''})
        self.assertEqual(releases.previous_manifest(listed, '7.9.9X-rc1'), {})

    def test_the_credits_line_names_everyone_the_project_lists(self):
        for name, proj in projects().items():
            with self.subTest(map=name):
                line = proj.release.credits_line()
                self.assertNotIn('{', line)
                self.assertIn(proj.release.contributors, line)
        self.assertIn(projects()['799x'].release.author, projects()['799x'].release.credits_line())

    def test_release_builds_check_every_addon_entry_point(self):
        solo = projects()['solo']
        self.assertEqual(build.entry_points(solo)[-2:], ['FF_EarlyInit', 'FF_MapInit'])
        self.assertIn('FF_Stats_Init', build.entry_points(solo))
        self.assertEqual(build.addon_imports(solo), ['war3mapImported\\FFZoom.fdf', 'war3mapImported\\FFZoom.toc'])

    def test_upkeep_label_formats_version_and_commit_hash(self):
        found = projects()
        self.assertEqual(found['799x'].release.upkeep('7.10.0'), '|cff00ff007.10.0')
        self.assertEqual(found['799x'].release.upkeep('7.10.0-rc1'), '|cff00ff007.10.0-rc1')
        self.assertEqual(found['799x'].release.upkeep('4b59fec'), '|cff00ff004b59fec')
        self.assertEqual(found['solo'].release.upkeep('1.8-2'), '|cff00ff001.8-2')
        self.assertEqual(found['solo'].release.upkeep('4b59fec'), '|cff00ff004b59fec')

    def test_build_stamps_upkeep_label_from_version_or_commit_hash(self):
        proj = projects()['799x']
        for label, branding, expected in (
            ('unreleased defaults to commit hash', None, '|cff00ff00abc1234'),
            ('release uses explicit version', build.Branding(upkeep_label=proj.release.upkeep('7.10.0')),
             '|cff00ff007.10.0'),
            ('release candidate uses rc version', build.Branding(upkeep_label=proj.release.upkeep('7.10.0-rc1')),
             '|cff00ff007.10.0-rc1'),
        ):
            with self.subTest(case=label), tempfile.TemporaryDirectory() as tmp:
                calls = []

                def fake_runner(tool, args=(), env=None):
                    calls.append((list(args), dict(env or {})))
                    return 0

                with unittest.mock.patch.object(build, 'stage_sources', return_value=Path(tmp)), \
                     unittest.mock.patch.object(build, 'pack'), \
                     unittest.mock.patch.object(build, 'stage_map_addons', return_value=Path(tmp)), \
                     unittest.mock.patch.object(build, 'check_reachable'), \
                     unittest.mock.patch.object(build, 'check_script'), \
                     unittest.mock.patch.object(releases, 'short_git_hash', return_value='abc1234'), \
                     unittest.mock.patch.object(toolchain, 'run_dotnet_tool', side_effect=fake_runner):
                    build.build(proj, 'test.w3x', out=Path(tmp), branding=branding)

                self.assertEqual(len(calls), 2)
                self.assertEqual(calls[0][1].get('FF_UPKEEP_LABEL'), expected)
                verify_args = calls[1][0]
                self.assertIn('--upkeep-label', verify_args)
                self.assertEqual(verify_args[verify_args.index('--upkeep-label') + 1], expected)


class CommitLintTest(unittest.TestCase):
    """Addresses, home-folder paths and listed words are flagged before they are committed; generic test values are not."""

    def test_findings(self):
        with tempfile.TemporaryDirectory() as work:
            file = Path(work) / 'notes.md'
            at, users, home = '@', 'Users', '/home/'   # assembled, so this file itself holds no finding
            file.write_text(f'mail me at someone{at}mail-host.net\nC:\\{users}\\Someone\\Documents\n{home}someone/src\n'
                            f'tester{at}example.org, C:\\{users.lower()}\\steamuser\\Documents, 1+x{at}users.noreply.github.com\n')
            found = [f.split(': ', 1)[1] for f in commit_lint.scan([str(file)])]
        self.assertEqual(found, ['an e-mail address', 'a Windows user folder', 'a Linux home folder'])

    def test_repository_is_clean(self):
        self.assertEqual(commit_lint.scan(commit_lint.tracked_and_staged()), [])

    def test_identities_with_a_lint_word_are_refused(self):
        at = '@'
        noreply = f'Some One <1+someone{at}users.noreply.github.com>'
        with unittest.mock.patch.object(commit_lint, 'lint_words', return_value=['listedword']):
            found = commit_lint.identity_findings([noreply, f'ListedWord <x{at}mail.example>', f'Other <listedword{at}x.org>'])
            self.assertEqual(found, ['ListedWord: a word from lint_words', 'Other: a word from lint_words'])
            # the clone's own identity must be a GitHub no-reply address; a contributor's commits keep theirs
            self.assertEqual(commit_lint.identity_findings([f'Other <other{at}mail.example>']), [])
            self.assertEqual(len(commit_lint.identity_findings([f'Other <other{at}mail.example>'], own=True)), 1)
            self.assertEqual(commit_lint.identity_findings([noreply], own=True), [])

    def test_the_commits_of_a_pull_request_use_a_no_reply_address(self):
        at = '@'
        author = {'GIT_AUTHOR_NAME': 'Dev', 'GIT_AUTHOR_EMAIL': f'1+dev{at}users.noreply.github.com'}
        noreply = {**author, 'GIT_COMMITTER_NAME': 'Dev', 'GIT_COMMITTER_EMAIL': author['GIT_AUTHOR_EMAIL']}
        other = {**author, 'GIT_COMMITTER_NAME': 'Dev', 'GIT_COMMITTER_EMAIL': f'dev{at}mail.example'}
        # (a git hook sets GIT_DIR and the like, which would send these commands to this repository)
        outside_hooks = {name: value for name, value in os.environ.items() if not name.startswith('GIT_')}
        with tempfile.TemporaryDirectory() as folder, unittest.mock.patch.object(commit_lint, 'ROOT', Path(folder)), \
                unittest.mock.patch.dict(os.environ, outside_hooks, clear=True):
            def git(*args: str, env: dict | None = None) -> None:
                subprocess.run(['git', *args], cwd=folder, env={**os.environ, **(env or {})}, check=True,
                               capture_output=True)

            git('init', '-b', 'main')
            git('commit', '--allow-empty', '-m', 'Base', env=other)
            git('switch', '-c', 'change')
            git('commit', '--allow-empty', '-m', 'First', env=noreply)
            output = io.StringIO()
            with contextlib.redirect_stdout(output):
                self.assertEqual(commit_lint.main(['main..change']), 0)
                git('commit', '--allow-empty', '-m', 'Second', env=other)
                self.assertEqual(commit_lint.main(['main..change']), 1)
            self.assertIn('Second', output.getvalue())
            self.assertNotIn('First', output.getvalue())

    def test_identities_of_the_commits_to_push(self):
        found = commit_lint.pushed_identities(['-1', 'HEAD'])
        self.assertTrue(found and all(re.fullmatch(r'.+ <[^<>]+>', line) for line in found), found)
        self.assertEqual(commit_lint.identity_findings(found), [])


class InstallTest(unittest.TestCase):
    """One active test map per family; earlier ones are archived, nothing is lost."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name) / 'Warcraft III' / 'Maps'
        self.root.mkdir(parents=True)
        self.builds = Path(self.temp.name) / 'builds'
        self.builds.mkdir()

    def tearDown(self):
        self.temp.cleanup()

    def built(self, name: str, content: bytes) -> Path:
        path = self.builds / name
        path.write_bytes(content)
        return path

    def test_second_install_archives_the_first(self):
        install(self.built('Solo v1.w3x', b'one'), 'Solo Foots', self.root)
        installed = install(self.built('Solo v2.w3x', b'two'), 'Solo Foots', self.root)

        self.assertEqual(installed, self.root / 'Tests' / 'Solo Foots' / 'Solo v2.w3x')
        self.assertEqual(sorted(p.name for p in (self.root / 'Tests' / 'Solo Foots').glob('*.w3x')), ['Solo v2.w3x'])
        self.assertEqual(sorted(p.name for p in (self.root / 'Solo Foots').glob('*.w3x')), ['Solo v2.w3x'])
        archived = list((self.root / 'Tests' / 'Solo Foots' / 'Test Archives').rglob('*.w3x'))
        self.assertEqual([p.read_bytes() for p in archived], [b'one'])
        self.assertEqual([p.read_bytes() for p in (self.root / 'Archive' / 'Solo Foots').rglob('*.w3x')], [b'one'])

    def test_reinstalling_the_same_map_changes_nothing(self):
        install(self.built('Solo v1.w3x', b'one'), 'Solo Foots', self.root)
        install(self.built('Solo v1.w3x', b'one'), 'Solo Foots', self.root)
        self.assertFalse((self.root / 'Tests' / 'Solo Foots' / 'Test Archives').exists())

    def test_live_maps_folder_is_never_touched(self):
        live = self.root / 'Foots' / 'Solo Foots'
        live.mkdir(parents=True)
        (live / 'Live.w3x').write_bytes(b'live')
        install(self.built('Solo v1.w3x', b'one'), 'Solo Foots', self.root)
        self.assertEqual([p.name for p in live.iterdir()], ['Live.w3x'])

    def test_staging_leaves_nothing_behind(self):
        install(self.built('Solo v1.w3x', b'one'), 'Solo Foots', self.root)
        self.assertEqual(list((self.root.parent / 'Map Install Staging').iterdir()), [])


if __name__ == '__main__':
    unittest.main()
