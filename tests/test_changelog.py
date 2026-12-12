"""Tests of the release changelog: reading pull request descriptions and choosing the pull requests of a release."""
import json
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))

import changelog  # noqa: E402
import pr  # noqa: E402
from changelog import Entry  # noqa: E402

BODY = """## What changes in the game

- Both: Hero: not from this section

## Changelog

<!-- - Solo: Hero: the template's example -->
- 799X: Hero: Tauren Chieftain: Shockwave damage 300 -> 250
- both: items: Boots of Speed: cost 250 gold
  instead of 300
* Solo: Towers shoot again
- made things better

## How it was tested

- 799X: Hero: not from this section either
"""


class DescriptionTest(unittest.TestCase):
    """What one pull request adds to the changelog."""

    def test_lines_of_the_changelog_section(self):
        found, left_out = changelog.entries('a title', BODY.replace('\n', '\r\n'))
        self.assertEqual(found, [
            Entry('799X', 'Heroes', 'Tauren Chieftain: Shockwave damage 300 -> 250'),
            Entry('Both maps', 'Items', 'Boots of Speed: cost 250 gold instead of 300'),
            Entry('Solo', 'Other', 'Towers shoot again')])
        self.assertEqual(left_out, ['made things better'])

    def test_the_title_counts_without_a_section(self):
        template = (ROOT / '.github/pull_request_template.md').read_text(encoding='utf-8')
        for body in ('', template):
            with self.subTest(body=body[:20]):
                self.assertEqual(changelog.entries('Import GitHub PR #9: 799X: Troop: Archer: range 600', body),
                                 ([Entry('799X', 'Troops', 'Archer: range 600')], []))
                self.assertEqual(changelog.entries('Release: new notes', body), ([], ['Release: new notes']))

    def test_none_says_there_is_nothing_to_list(self):
        self.assertEqual(changelog.entries('799X: tidy the script', '## Changelog\n\n- None.\n'), ([], []))

    def test_a_line_without_a_change_is_left_out(self):
        for line in ('799X:', '799X: Hero:', 'Hero: 799X: range 600'):
            with self.subTest(line=line):
                self.assertIsNone(changelog.parse(line))

    def test_an_imported_pull_request_keeps_its_lines(self):
        answers = [[], {'number': 80}]
        github_pr = {'number': 9, 'title': 'Archers', 'body': BODY}
        with unittest.mock.patch.object(pr, 'api_json', side_effect=answers) as api:
            pr.open_gitea_pr('http://forge/api', 'o/r', github_pr, 'http://hub', '')
        sent = api.call_args.kwargs['data']
        self.assertEqual(changelog.entries(sent['title'], sent['body']), changelog.entries('Archers', BODY))


class ReleaseChangelogTest(unittest.TestCase):
    """Which pull requests a release lists, in a real Git repository."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.clone = Path(folder.name)
        self.git('init', '--quiet')
        self.releases, self.pulls = [], []

    def git(self, *args: str) -> str:
        """Runs git in the test repository."""
        return subprocess.run(['git', '-c', 'user.name=t', '-c', 'user.email=t@example.com', *args], cwd=self.clone,
                              capture_output=True, text=True, check=True).stdout.strip()

    def merge(self, number: int, line: str) -> None:
        """Adds a commit and the merged pull request that brought it."""
        self.git('commit', '--quiet', '--allow-empty', '--no-verify', '-m', line)
        self.pulls.insert(0, {'number': number, 'title': f'PR {number}', 'body': f'## Changelog\n- {line}',
                              'merged': True, 'merged_at': f'2026-12-{number:02}',
                              'merge_commit_sha': self.git('rev-parse', 'HEAD')})

    def release(self, version: str) -> None:
        """Tags and publishes the current commit."""
        self.git('tag', version)
        self.releases.insert(0, {'tag_name': version, 'created_at': f'2026-12-{len(self.releases) + 1:02}'})

    def changes(self, version: str) -> str:
        """The changelog of `version` at the current commit."""
        return changelog.changelog(self.pulls, self.releases, version, self.clone)[0]

    def test_a_candidate_continues_the_last_release_and_a_full_release_the_last_full_one(self):
        self.merge(1, '799X: Hero: Lich: new')
        self.assertEqual(self.changes('7.9.0'), '')
        self.release('7.9.0')
        self.merge(2, '799X: Hero: Lich: mana 100 -> 90')
        self.release('7.10.0-rc1')
        self.merge(3, 'Both: Gold: more per kill')
        self.pulls.append({'number': 4, 'title': '799X: closed, not merged', 'merged': False, 'merge_commit_sha': None})
        self.releases.append({'tag_name': 'blobs', 'created_at': '2026-12-30'})
        self.assertEqual(self.changes('7.10.0-rc2'), '### Changes since 7.10.0-rc1\n\n#### Both maps\n\n**Gold**\n\n'
                                                     '- more per kill')
        self.assertEqual(self.changes('7.10.0'), '### Changes since 7.9.0\n\n#### Both maps\n\n**Gold**\n\n'
                                                 '- more per kill\n\n#### 799X\n\n**Heroes**\n\n'
                                                 '- **Lich:** mana 100 -> 90')

    def test_a_rerun_lists_the_same_changes(self):
        self.merge(1, '799X: Hero: Lich: new')
        self.release('7.10.0-rc1')
        self.merge(2, '799X: UI: Leaver Gold bar: smaller')
        before = self.changes('7.10.0-rc2')
        self.release('7.10.0-rc2')
        self.assertIn('- **Leaver Gold bar:** smaller', before)
        self.assertEqual(self.changes('7.10.0-rc2'), before)

    def test_a_merge_commit_the_clone_does_not_have_counts_by_its_date(self):
        self.merge(1, '799X: Hero: Lich: new')
        self.release('7.10.0-rc1')
        self.releases[0]['created_at'] = '2026-12-02T12:00:00+01:00'
        for number, branch in ((2, 'main'), (3, 'main'), (4, 'dev')):
            self.pulls.append({'number': number, 'title': f'799X: Gold: change {number}', 'body': '', 'merged': True,
                               'merged_at': f'2026-12-{number:02}T11:00:00+00:00', 'merge_commit_sha': f'{number:040}',
                               'base': {'ref': branch}})
        self.pulls[-3]['merged_at'] = '2026-12-02T10:59:00+00:00'
        self.assertEqual(self.changes('7.10.0-rc2'),
                         '### Changes since 7.10.0-rc1\n\n#### 799X\n\n**Gold**\n\n- change 3')

    def test_a_clone_without_the_tag_says_so(self):
        self.merge(1, '799X: Hero: Lich: new')
        self.releases = [{'tag_name': '7.10.0-rc1', 'created_at': '2026-12-01'}]
        with self.assertRaisesRegex(RuntimeError, 'git fetch --tags'):
            self.changes('7.10.0-rc2')


class PullRequestCheckTest(unittest.TestCase):
    """The warning a pull request's check prints."""

    def test_warns_about_lines_off_the_pattern(self):
        with tempfile.TemporaryDirectory() as folder:
            event = Path(folder) / 'event.json'
            event.write_text(json.dumps({'pull_request': {'title': 'a title', 'body': BODY}}), encoding='utf-8')
            result = subprocess.run([sys.executable, str(ROOT / 'tools/ff/changelog.py'), str(event)],
                                    capture_output=True, text=True, check=True)
        self.assertIn('::warning::Not in the release changelog: "made things better"', result.stdout)
        self.assertIn('changelog: 3 line(s)', result.stdout)


if __name__ == '__main__':
    unittest.main()
