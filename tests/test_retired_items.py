"""Retired item definitions and the disabled custom-hero shop must stay out of both maps."""
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RETIRED = json.loads((ROOT / 'tests' / 'retired_items.json').read_text(encoding='utf-8'))


class RetiredItemTest(unittest.TestCase):
    def test_no_definitions_or_runtime_references(self):
        for family, codes in RETIRED.items():
            project = ROOT / 'projects' / family
            ids = set(codes)
            self.assertEqual(len(ids), len(codes))
            for source in [*(project / 'objects').glob('*.txt'), *(project / 'src').glob('*.j'),
                           *(project / 'addons').glob('*.j'), *(ROOT / 'shared').rglob('*.j'),
                           *(ROOT / 'league').glob('*.j')]:
                with self.subTest(family=family, source=source.name):
                    # FourCCs are case-sensitive. Lowercase z001 is a different unit.
                    raw = source.read_text(encoding='utf-8')
                    refs = set(re.findall(r'(?<![a-zA-Z0-9_])([a-zA-Z0-9]{4})(?![a-zA-Z0-9_])', raw))
                    self.assertFalse(ids & refs, sorted(ids & refs))

    def test_banish_and_gameplay_items_remain(self):
        for family in RETIRED:
            p = ROOT / 'projects' / family
            abilities = (p / 'objects/war3map.w3a.txt').read_text(encoding='utf-8')
            items = (p / 'objects/war3map.w3t.txt').read_text(encoding='utf-8')
            self.assertRegex(abilities, r'(?m)^\[AHbn(?: |\])')
            for uid in ('I001', 'I012', 'ICPP'):
                self.assertRegex(items, rf'(?m)^\[{uid}(?: |\])')
        script = (ROOT / 'projects/799x/src/war3map.j').read_text(encoding='utf-8')
        self.assertNotIn('FFCH_', script)
        self.assertIn('X033', RETIRED['799x'])
