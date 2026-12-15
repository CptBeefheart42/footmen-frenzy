"""Check the 799X ratling changes against the reviewed values."""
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
            ('A0KE', 'aare', {1: 500.0}),
            ('A0KE', 'acas', {1: 0.0}),
            ('A0KE', 'adur', {1: 30.0, 2: 30.0, 3: 30.0, 4: 30.0, 5: 30.0, 6: 30.0}),
            ('A0KE', 'ahdu', {1: 30.0, 2: 30.0, 3: 30.0, 4: 30.0, 5: 30.0, 6: 30.0}),
            ('A0KE', 'amcs', {1: 50, 2: 75, 3: 75, 4: 75, 5: 75, 6: 75}),
            ('A0KE', 'apri', {0: 0}),
            ('A0KE', 'aran', {1: 750.0}),
            ('A0KE', 'spl1', {1: 0.4, 2: 0.55, 3: 0.6, 4: 0.6, 5: 0.6, 6: 0.6}),
            ('A0KE', 'spl2', {1: 8, 2: 10, 3: 12, 4: 14, 5: 16, 6: 20}),
            ('ADEC', 'Ncs1', {5: 0.0, 6: 0.0}),
            ('ADEC', 'Ncs4', {5: 0.0, 6: 0.0}),
            ('ADEC', 'Ncs5', {1: 0.1, 2: 0.1, 3: 0.1, 4: 0.1}),
            ('ADEC', 'acas', {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}),
            ('ADEC', 'amcs', {1: 80, 2: 80, 3: 80, 4: 90, 5: 90, 6: 90}),
            ('ADEC', 'apri', {0: 0}),
            ('ADEC', 'arlv', {0: 1}),
            ('Ar5b', 'Blo2', {1: 0.25}),
            ('Ar5b', 'acas', {1: 0.0}),
            ('Ar5b', 'amcs', {1: 30, 2: 35, 3: 35, 4: 35, 5: 35, 6: 35}),
            ('Ar5b', 'apri', {0: 11}),
            ('Ar5b', 'aran', {1: 600.0}),
            ('Ar5u', 'Hbz5', {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}),
            ('Ar5u', 'acas', {4: 0.75, 5: 0.75, 6: 0.75}),
            ('Ar5u', 'adur', {4: 0.0}),
            ('Ar5u', 'ahdu', {4: 0.0}),
            ('Ar5u', 'alev', {0: 6}),
            ('Ar5u', 'amcs', {1: 150, 2: 150, 3: 150}),
            ('Ar5u', 'apri', {0: 0}),
            ('Ar5u', 'aran', {1: 800.0}),
            ('E011', 'ufoo', {0: 5}),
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
        self.assertIn('if ( not ( ModuloInteger(udg_SovietSniper_DB_Duration[udg_SovietSniper_CV], 75) == 0 ) ) then', script)
        self.assertIn('if ( not ( udg_SovietSniper_DB_Duration[udg_SovietSniper_CV] != 75 ) ) then', script)
