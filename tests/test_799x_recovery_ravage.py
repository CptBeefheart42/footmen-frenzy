"""Check the 799X ravage changes against the reviewed values."""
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
            ('Arv2', 'acdn', {1: 8.0, 2: 8.5, 3: 9.0, 4: 9.5, 5: 9.5, 6: 9.5}),
            ('Arv2', 'alev', {0: 6}),
            ('Arv2', 'amcs', {5: 75, 6: 75}),
            ('Arv2', 'aran', {1: 600.0, 2: 625.0, 3: 650.0, 4: 700.0, 5: 750.0, 6: 800.0}),
            ('O000', 'uhab', {0: 'Arv2,A0AC,A0HF,AHre'}),
        ]
        for code, field, ranks in expected:
            for level, value in ranks.items():
                with self.subTest(code=code, field=field, level=level):
                    result = actual[code, field, level]
                    if isinstance(value, float):
                        self.assertAlmostEqual(result, value, places=5)
                    else:
                        self.assertEqual(result, value)
