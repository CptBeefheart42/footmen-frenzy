"""Check the object links that the ported hero triggers use on both league maps."""
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

def fields(path):
    return {obj.code: {(c.field, c.level): c.value for c in obj.cells} for obj in read(path)}

class OvernightHeroKits(unittest.TestCase):
    def test_akama_spell_and_dummy_ranks(self):
        for family in ('799x', 'solo'):
            with self.subTest(map=family):
                folder = ROOT / 'projects' / family / 'objects'
                heroes = fields(folder/'war3map.w3u.txt')
                spells = fields(folder/'war3map.w3a.txt')
                self.assertEqual(heroes['E00Z']['uhab',0].split(',')[-1], 'AkSv')
                self.assertEqual(spells['AkSv']['alev',0], 3)
                for rank, radius in enumerate((500,600,700), 1):
                    self.assertEqual(spells['AkSi']['aare',rank], radius)
                    self.assertAlmostEqual(spells['AkSi']['ahdu',rank], 1.10)

    def test_cat_has_drunken_haze_in_the_old_cleave_slot(self):
        for family in ('799x','solo'):
            folder = ROOT / 'projects' / family / 'objects'
            heroes = fields(folder/'war3map.w3u.txt')
            self.assertEqual(heroes['E00U']['uhab',0].split(',')[2], 'AChz')
            self.assertIn('AChz', fields(folder/'war3map.w3a.txt'))
