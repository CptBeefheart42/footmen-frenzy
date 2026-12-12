"""799X's troops spawn at the RC6 pace and pay the RC6 kill bounties."""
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

# Spawn slot -> the gold bounty bases the script assigns to it, in script order.
BOUNTIES = {
    3: (34, 40, 38), 9: (38, 40, 38), 17: (23, 38, 37), 21: (41, 40, 39), 23: (38, 40, 38),
    26: (39,), 27: (38,), 31: (38,), 39: (38,), 44: (37,),
}


class TroopWavesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.script = SCRIPT.read_text(encoding='utf-8', errors='surrogateescape')

    def test_spawn_intervals(self):
        found = re.findall(r'set ffgs_spawn_interval\[(\d+)\]=([\d.]+)', self.script)
        self.assertEqual({int(slot): float(seconds) for slot, seconds in found}, INTERVALS)

    def test_bounties(self):
        for slot, golds in BOUNTIES.items():
            with self.subTest(slot=slot):
                found = re.findall(rf'set udg_unit_bounty_base\[{slot}\]=(\d+)', self.script)
                self.assertEqual(tuple(map(int, found)), golds)


if __name__ == '__main__':
    unittest.main()
