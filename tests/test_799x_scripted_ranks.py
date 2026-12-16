"""Check the five 799X scripted spells against the reviewed values."""
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

MAP = ROOT / 'projects' / '799x'


class ScriptedRankTest(unittest.TestCase):
    def test_fields(self):
        actual = {}
        for ext in ('w3u', 'w3a'):
            for suffix in ('', 'Skin'):
                for obj in read(MAP / 'objects' / f'war3map{suffix}.{ext}.txt'):
                    for cell in obj.cells:
                        actual[obj.code, cell.field, cell.level] = cell.value
        expected = [
            ('A06T', 'Oeq2', {5: 0.0, 6: 0.0}),
            ('A06T', 'Oeq3', {5: 0.0, 6: 0.0}),
            ('A06T', 'adur', {5: 0.0, 6: 0.0}),
            ('A06T', 'ahdu', {5: 0.0, 6: 0.0}),
            ('A08G', 'Osh1', {5: 0.0, 6: 0.0}),
            ('A08G', 'Osh2', {5: 0.0, 6: 0.0}),
            ('A08G', 'Osh3', {5: 0.0, 6: 0.0}),
            ('A08G', 'Osh4', {5: 0.0, 6: 0.0}),
            ('A08G', 'aare', {5: 0.0, 6: 0.0}),
            ('A0CK', 'Oeq2', {5: 0.0, 6: 0.0}),
            ('A0CK', 'Oeq3', {5: 0.0, 6: 0.0}),
            ('A0CK', 'adur', {5: 0.0, 6: 0.0}),
            ('A0CK', 'ahdu', {5: 0.0, 6: 0.0}),
            ('A0EC', 'Ucs1', {5: 0.0, 6: 0.0}),
            ('A0EC', 'Ucs2', {5: 0.0, 6: 0.0}),
            ('A0EC', 'Ucs4', {5: 0.0, 6: 0.0}),
            ('A0EC', 'aare', {5: 0.0, 6: 0.0}),
            ('A0GU', 'Ucs1', {5: 0.0, 6: 0.0}),
            ('A0GU', 'Ucs2', {5: 0.0, 6: 0.0}),
            ('A0GU', 'Ucs4', {5: 0.0, 6: 0.0}),
            ('A0GU', 'aare', {5: 0.0, 6: 0.0}),
        ]
        for code, field, ranks in expected:
            for level, value in ranks.items():
                with self.subTest(code=code, field=field, level=level):
                    result = actual[code, field, level]
                    if isinstance(value, float):
                        self.assertAlmostEqual(result, value, places=5)
                    else:
                        self.assertEqual(result, value)
