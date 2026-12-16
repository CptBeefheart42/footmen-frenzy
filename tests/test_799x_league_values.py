"""Compare the 799X roster and spell data with the reviewed League values."""
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

MAP = ROOT / 'projects' / '799x'
CASES = ROOT / 'tests' / 'league799x'


class LeagueBalanceTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cells = {}
        for ext in ('w3u', 'w3a'):
            for suffix in ('', 'Skin'):
                for obj in read(MAP / 'objects' / f'war3map{suffix}.{ext}.txt'):
                    for c in obj.cells:
                        cls.cells[obj.code, c.field, c.level, c.pointer] = c.value
        cls.script = (MAP / 'src' / 'war3map.j').read_text(encoding='utf-8')

    def test_league_values(self):
        cases = sorted(CASES.glob('*.json'))
        self.assertTrue(cases, 'Missing League cases')
        for path in cases:
            case = json.loads(path.read_bytes())
            self.assertTrue(case['fields'] or case['script'], path.name)
            for code, field, pointer, ranks in case['fields']:
                for level, expected in ranks.items():
                    with self.subTest(topic=path.stem, code=code, field=field, level=level, pointer=pointer):
                        actual = self.cells[code, field, int(level), pointer]
                        if isinstance(expected, float):
                            self.assertAlmostEqual(actual, expected, places=5)
                        else:
                            self.assertEqual(actual, expected)
            for line in case['script']:
                with self.subTest(topic=path.stem, line=line):
                    self.assertTrue(re.search(r'(?m)^[ \t]*' + re.escape(line) + r'[ \t]*$', self.script),
                                    'Missing reviewed assignment ' + line)

