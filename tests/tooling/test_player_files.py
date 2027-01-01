"""The player's own files around an e2e run (tests/e2e/player_files.py) and a scenario with several starts."""
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'tools' / 'ff'), str(ROOT / 'tools'), str(ROOT)]

import e2e  # noqa: E402
from build import BuildError  # noqa: E402
from tests.e2e.player_files import PlayerFiles, copy_files  # noqa: E402


class Folders(unittest.TestCase):
    """Empty folders of a client and of a run."""

    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.data, self.brought = self.root / 'CustomMapData', self.root / 'player'
        self.data.mkdir()
        self.brought.mkdir()


class PlayerFilesTest(Folders):
    """A run sees only what it brings, and the client's own files come back."""

    def play(self, folder=None, broken=False):
        """One run that finds what is there, and whose map saves ff-settings.txt."""
        with PlayerFiles(self.data, self.root, folder):
            found = {p.name: p.read_text() for p in self.data.iterdir()}
            (self.data / 'ff-settings.txt').write_text('saved in the run')
            if broken:
                raise KeyboardInterrupt
        return found

    def test_the_clients_own_files_are_away_and_come_back(self):
        (self.data / 'ff-config.txt').write_text('own')
        self.assertEqual(self.play(), {})
        self.assertEqual({p.name: p.read_text() for p in self.data.iterdir()}, {'ff-config.txt': 'own'})

    def test_a_folder_goes_in_and_comes_out_as_the_game_left_it(self):
        (self.data / 'ff-settings.txt').write_text('own')
        (self.brought / 'ff-config.txt').write_text('brought')
        self.assertEqual(self.play(self.brought), {'ff-config.txt': 'brought'})
        self.assertEqual({p.name: p.read_text() for p in self.brought.iterdir()},
                         {'ff-config.txt': 'brought', 'ff-settings.txt': 'saved in the run'})
        self.assertEqual((self.data / 'ff-settings.txt').read_text(), 'own')

    def test_a_copy_of_the_moment_stays_as_it_was(self):
        (self.data / 'ff-settings.txt').write_text('before')
        (self.data / 'ff_result.txt').write_text('no player file')
        copy_files(self.data, self.root / 'start' / 'changed')
        (self.data / 'ff-settings.txt').write_text('after')
        self.assertEqual({p.name: p.read_text() for p in (self.root / 'start' / 'changed').iterdir()}, {'ff-settings.txt': 'before'})

    def test_after_an_error_and_after_a_power_cut(self):
        (self.data / 'ff-settings.txt').write_text('own')
        with self.assertRaises(KeyboardInterrupt):
            self.play(broken=True)
        self.assertEqual((self.data / 'ff-settings.txt').read_text(), 'own')
        PlayerFiles(self.data, self.root).__enter__()  # never left: the PC went off
        (self.data / 'ff-settings.txt').write_text('of the broken run')
        self.assertEqual(self.play(), {})
        self.assertEqual((self.data / 'ff-settings.txt').read_text(), 'own')


class StartsTest(Folders):
    """What the player's files are before each start."""

    def test_files_and_changes(self):
        start = e2e.Start('again', files={'ff-config.txt': 'after-7.10.0/ff-config.txt'},
                          change={'ff-settings.txt': {'pool.keep=150': 'pool.keep=15x'}})
        (self.brought / 'ff-settings.txt').write_text('FFS1;pool.keep=150')
        e2e.prepare_player(start, self.brought)
        self.assertEqual((self.brought / 'ff-settings.txt').read_text(), 'FFS1;pool.keep=15x')
        self.assertIn('2600|K1', (self.brought / 'ff-config.txt').read_text())

    def test_a_choice_that_was_not_saved_stops_the_run(self):
        with self.assertRaisesRegex(BuildError, 'does not hold "pool.keep=150"'):
            e2e.prepare_player(e2e.Start('again', change={'ff-settings.txt': {'pool.keep=150': 'x'}}), self.brought)

    def test_every_scenarios_plan_can_be_read(self):
        for plan in (ROOT / 'tests' / 'e2e' / 'addons').glob('*/starts.json'):
            starts = e2e.starts(plan.parent.name)
            self.assertEqual(len({start.name for start in starts}), len(json.loads(plan.read_text())), plan)
            for start in starts:
                for source in start.files.values():
                    self.assertTrue((e2e.PLAYER_FILES / source).is_file(), source)
        self.assertEqual(e2e.starts('observer'), [e2e.Start()])


if __name__ == '__main__':
    unittest.main()
