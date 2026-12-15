"""Check the 799X khan changes against the reviewed values."""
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
            ('O00X', 'uinp', {0: 1.7}),
            ('O00X', 'uint', {0: 15}),
            ('O00X', 'ustp', {0: 1.8}),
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
        self.assertIn('udg_hero_INT_base[71]=15', script)
        self.assertIn('udg_hero_STR_inc[71]=1.8', script)
        self.assertIn('udg_hero_INT_inc[71]=1.7', script)
