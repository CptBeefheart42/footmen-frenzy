"""799X's troops spawn at the RC6 pace; its Tier 1 ranged troops pay 3 gold less per kill than in RC6."""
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
    3: (31, 37, 35), 9: (35, 37, 35), 17: (20, 35, 34), 21: (38, 37, 36), 23: (35, 37, 35),
    26: (36,), 27: (35,), 31: (35,), 39: (35,), 44: (34,),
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
