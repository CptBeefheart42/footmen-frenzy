"""Shere-Khan's Tiger Swipe hit, cap and tooltips match each map's balance values."""
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read


class TigerSwipeTest(unittest.TestCase):
    def test_damage_and_tooltips(self):
        expected_damage = {
            '799x': [80, 130, 190, 275, 375, 575],
            'solo': [95, 150, 215, 275, 375, 575],
        }
        expected_aoe = {
            '799x': [250, 275, 300, 350, 375, 400],
            'solo': [300, 300, 350, 350, 375, 400],
        }
        for family in ('799x', 'solo'):
            damage = expected_damage[family]
            project = ROOT / 'projects' / family
            cells = {}
            for stem in ('war3map', 'war3mapSkin'):
                for row in read(project / 'objects' / (stem + '.w3a.txt')):
                    if row.code == 'A0DG':
                        for c in row.cells:
                            cells[c.field, c.level, c.pointer] = c.value
            wts = (project / 'src/war3map.wts').read_text(encoding='utf-8-sig')
            with self.subTest(map=family):
                self.assertEqual(cells['alev', 0, 0], 6)
                ranks = range(1, 7)
                self.assertEqual([cells['Efk1', i, 1] for i in ranks], damage)
                self.assertEqual([cells['aare', i, 0] for i in ranks], expected_aoe[family])
                self.assertEqual([cells['Efk2', i, 2] for i in ranks],
                                 [1000, 1600, 2500, 3200, 4400, 7500])
                for rank in range(7):
                    tip = cells['aub1' if rank else 'arut', rank, 0]
                    if tip.startswith('TRIGSTR_'):
                        key = int(tip[8:])
                        tip = re.search(rf'(?ms)^STRING +0*{key}\b[^{{]*{{\n(.*?)\n}}', wts)[1]
                    levels = [rank] if rank else list(ranks)
                    refs = re.findall(r'<A0DG,DataA(\d+)>', tip)
                    if refs:
                        self.assertEqual(list(map(int, refs)), levels)
                    else:
                        hits = re.findall(r'Deals (\d+) damage to each', tip)
                        self.assertEqual(list(map(int, hits)), [damage[i-1] for i in levels])
