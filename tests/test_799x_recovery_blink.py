"""Check the 799X blink changes against the reviewed values."""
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
            ('A0D5', 'Ebl2', {6: 0.0}),
            ('A0LZ', 'Ebl2', {6: 0.0}),
            ('AEbl', 'Ebl2', {6: 0.0}),
        ]
        for code, field, ranks in expected:
            for level, value in ranks.items():
                with self.subTest(code=code, field=field, level=level):
                    result = actual[code, field, level]
                    if isinstance(value, float):
                        self.assertAlmostEqual(result, value, places=5)
                    else:
                        self.assertEqual(result, value)
