"""The texts of the map's page "What's new", made from the release notes (tools/ff/whats_new.py)."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))

import whats_new  # noqa: E402

NOTES = ROOT / 'docs' / 'release-notes'
TWO_LISTS = """### Changes since 8.0.0-rc1

- **Leavers:** teammates pick a hero for a player who left (`H00A`/`H00B`) at `4:50` | sharp.

### Changes since 7.9.9W-rc6

> Full list.

#### 799X

**Heroes**
- **Tauren Chieftain:** Shockwave damage `300 -> 250`.
  - a line *below* it

**Unchanged on purpose**
- Nothing to see here.

#### Solo

- **Towers:** shoot again.
"""


class NewsTest(unittest.TestCase):
    """Two lists from one file: the newest version's own changes, then everything since the last stable version."""

    def write(self, text: str, name: str = '8.0.0.md') -> Path:
        """A release notes file in a folder of its own."""
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        path = Path(folder.name) / name
        path.write_text(text, encoding='utf-8')
        return path

    def test_two_lists(self):
        newest, stable = whats_new.news(self.write(TWO_LISTS), '799X')
        self.assertEqual((newest.title, newest.since), ('New in 8.0.0', '8.0.0-rc1'))
        self.assertEqual(newest.lines, ['- |cfffcd312Leavers:|r teammates pick a hero for a player who left at 4:50 || sharp.'])
        self.assertEqual((stable.title, stable.since), ('All since 7.9.9W', '7.9.9W-rc6'))
        self.assertEqual(stable.lines, ['|cfffcd312Heroes|r', '- |cfffcd312Tauren Chieftain:|r Shockwave damage 300 -> 250.',
                                        '- a line below it'])
        self.assertEqual(whats_new.news(self.write(TWO_LISTS), 'Solo')[1].lines, ['- |cfffcd312Towers:|r shoot again.'])

    def test_one_list(self):
        found = whats_new.news(self.write(TWO_LISTS.split('### Changes since 7')[0]), '799X')
        self.assertEqual([(entry.title, entry.since) for entry in found], [('New in 8.0.0', '8.0.0-rc1')])
        self.assertIn('FF_NEWS_LISTS = 1\n', whats_new.addon(self.write(TWO_LISTS.split('### Changes since 7')[0]), '799X'))

    def test_notes_without_a_list_are_an_error(self):
        for text in ('Just words.', '### Changes since 7.0.0\n\n> nothing\n'):
            with self.assertRaises(ValueError):
                whats_new.news(self.write(text), '799X')

    def test_the_newest_file(self):
        names = ['7.10.0-rc5.md', '7.10.0.md', '7.9.0.md', '7.10.0-rc12.md']
        folder = self.write('x', names[0]).parent
        for name in names:
            (folder / name).write_text('x', encoding='utf-8')
        self.assertEqual(whats_new.newest_notes(folder).name, '7.10.0.md')
        (folder / '7.11.0-rc1.md').write_text('x', encoding='utf-8')
        self.assertEqual(whats_new.newest_notes(folder).name, '7.11.0-rc1.md')

    def test_a_release_needs_its_own_notes(self):
        """Without them the page "What's new" of the new map would show the last version's changes."""
        folder = self.write('x', '7.10.0.md').parent
        whats_new.check_version(folder, '7.10.0')
        with self.assertRaisesRegex(ValueError, r'7\.10\.0\.md.*7\.10\.1\.md'):
            whats_new.check_version(folder, '7.10.1')

    def test_every_release_notes_file_since_two_lists_exist(self):
        """Real notes: no text is too long for the game, and no markdown or object code is left."""
        for path in NOTES.glob('*.md'):
            with self.subTest(path.name):
                for entry in whats_new.news(path, '799X'):
                    self.assertTrue(entry.lines)
                    for line in entry.lines:
                        self.assertLessEqual(len(line.encode()), whats_new.LINE_MAX)
                        self.assertNotRegex(line, r'`|\*\*|\n')
                strings = re.findall(r'"((?:[^"\\]|\\.)*)"', whats_new.addon(path, '799X'))
                self.assertLessEqual(max(len(text.encode()) for text in strings), 1023)

    def test_a_long_line_is_cut_at_a_space(self):
        long = ' '.join(['word'] * 400)
        parts = whats_new.split(long)
        self.assertEqual(' '.join(parts), long)
        self.assertTrue(all(len(part) <= whats_new.LINE_MAX for part in parts))


if __name__ == '__main__':
    unittest.main()
