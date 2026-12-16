"""799X's troops spawn at the RC6 pace and pay the RC6 kill bounties."""
from pathlib import Path
import re
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'projects' / '799x' / 'src' / 'war3map.j'

# Spawn slot -> the RC6 gold bounty bases the script assigns to it, in script order.
BOUNTIES = {
    3: (34, 40, 38), 9: (38, 40, 38), 17: (23, 38, 37), 21: (41, 40, 39), 23: (38, 40, 38),
    26: (39,), 27: (38,), 31: (38,), 39: (38,), 44: (37,),
}


class TroopWavesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.script = SCRIPT.read_text(encoding='utf-8', errors='surrogateescape')

    def test_spawn_intervals(self):
        # RC6 uses its original periodic spawn triggers (8.00 / 6.25 / 8.75 s), not the 799X FFGS rewrite.
        self.assertNotIn('ffgs_spawn_interval', self.script)
        self.assertIn('TriggerRegisterTimerEventPeriodic(gg_trg_eight_new, 8.00)', self.script)
        self.assertIn('TriggerRegisterTimerEventPeriodic(gg_trg_five, 6.25)', self.script)
        self.assertIn('TriggerRegisterTimerEventPeriodic(gg_trg_ten, 8.75)', self.script)

    def test_bounties(self):
        for slot, golds in BOUNTIES.items():
            with self.subTest(slot=slot):
                found = re.findall(rf'set udg_unit_bounty_base\[{slot}\]=(\d+)', self.script)
                self.assertEqual(tuple(map(int, found)), golds)


if __name__ == '__main__':
    unittest.main()
