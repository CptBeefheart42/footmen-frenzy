"""Check the 799X jaina changes against the reviewed values."""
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
            ('A046', 'Nbf5', {5: 0.0, 6: 0.0}),
            ('A046', 'Ucs1', {1: 80.0, 3: 190.0, 4: 250.0, 5: 325.0, 6: 570.0}),
            ('A046', 'aran', {1: 500.0, 2: 525.0, 3: 550.0, 4: 575.0, 5: 600.0, 6: 650.0}),
        ]
        for code, field, ranks in expected:
            for level, value in ranks.items():
                with self.subTest(code=code, field=field, level=level):
                    result = actual[code, field, level]
                    if isinstance(value, float):
                        self.assertAlmostEqual(result, value, places=5)
                    else:
                        self.assertEqual(result, value)
