"""799X's troops spawn at the RC6 pace."""
from pathlib import Path
import re
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'projects' / '799x' / 'src' / 'war3map.j'

# Spawn slots -> seconds between two waves.
INTERVALS = {
    **{slot: 8.00 for slot in [*range(0, 14), *range(31, 44)]},
    **{slot: 6.25 for slot in [*range(14, 21), *range(44, 51)]},
    **{slot: 8.75 for slot in range(21, 31)},
}

class TroopWavesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.script = SCRIPT.read_text(encoding='utf-8', errors='surrogateescape')

    def test_spawn_intervals(self):
        found = re.findall(r'set ffgs_spawn_interval\[(\d+)\]=([\d.]+)', self.script)
        self.assertEqual({int(slot): float(seconds) for slot, seconds in found}, INTERVALS)


if __name__ == '__main__':
    unittest.main()
