"""Check the 799X sniper changes against the reviewed values."""
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

MAP = ROOT / 'projects' / '799x'


class RecoveryTest(unittest.TestCase):
    def test_fields(self):
        actual = {}
        for ext in ('w3u', 'w3a'):
            for suffix in ('', 'Skin'):
                for obj in read(MAP / 'objects' / f'war3map{suffix}.{ext}.txt'):
                    for cell in obj.cells:
                        actual[obj.code, cell.field, cell.level] = cell.value
        expected = [
            ('A08W', 'alev', {0: 3}),
            ('A0OE', 'Ucs1', {5: 0.0, 6: 0.0}),
            ('A0OE', 'Ucs2', {5: 0.0, 6: 0.0}),
            ('A0OE', 'Ucs3', {5: 0.0, 6: 0.0}),
            ('A0OE', 'Ucs4', {5: 0.0, 6: 0.0}),
            ('A0OE', 'aare', {5: 0.0, 6: 0.0}),
            ('A0OF', 'Htb1', {5: 0.0, 6: 0.0}),
            ('A0OF', 'acdn', {5: 0.0, 6: 0.0}),
            ('A0OF', 'ahdu', {1: 1.0, 2: 1.25, 3: 1.5, 4: 1.75, 5: 2.0, 6: 2.0}),
            ('A0OF', 'amcs', {5: 0, 6: 0}),
            ('AREW', 'Owk1', {1: 0.75, 2: 0.75, 3: 0.75, 4: 0.75, 5: 0.75, 6: 0.75}),
            ('AREW', 'Owk2', {1: 0.1}),
            ('ARPA', 'acas', {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0, 6: 0.0}),
            ('ARPA', 'acdn', {2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0, 6: 0.0}),
            ('ARPA', 'adur', {1: 5.0, 2: 5.0, 3: 5.0, 4: 5.0, 5: 5.0, 6: 5.0}),
            ('ARPA', 'ahdu', {2: 5.0, 3: 5.0, 4: 5.0, 5: 5.0, 6: 5.0}),
            ('ARPA', 'amcs', {2: 0, 3: 0, 4: 0, 5: 0, 6: 0}),
            ('Asnf', 'acdn', {1: 4.0, 2: 4.0, 3: 3.5, 4: 3.0, 5: 2.5, 6: 2.0}),
            ('Asnf', 'alev', {0: 6}),
            ('Asnf', 'amcs', {1: 50, 2: 50, 3: 40, 4: 40, 5: 40, 6: 40}),
            ('Asnf', 'aran', {2: 750.0, 3: 800.0, 4: 825.0, 5: 850.0, 6: 900.0}),
            ('H036', 'uhab', {0: 'AREW,A0OE,Asnf,A08W'}),
        ]
        for code, field, ranks in expected:
            for level, value in ranks.items():
                with self.subTest(code=code, field=field, level=level):
                    result = actual[code, field, level]
                    if isinstance(value, float):
                        self.assertAlmostEqual(result, value, places=5)
                    else:
                        self.assertEqual(result, value)

    def test_script(self):
        script = (MAP / 'src' / 'war3map.j').read_text(encoding='utf-8')
        self.assertIn('FF_SniperFadeRemaining[udg_SovietSniper_CV]=0.76', script)
        self.assertIn('FF_SniperSavedRange1[udg_SovietSniper_CV]', script)
