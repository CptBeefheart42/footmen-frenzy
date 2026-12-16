import json
import unittest
from pathlib import Path


class CreditsTest(unittest.TestCase):
    def test_authors_and_items(self):
        folder = Path(__file__).resolve().parents[1] / 'projects' / '799x'
        release = json.loads((folder / 'project.json').read_bytes())['release']
        strings = (folder / 'src' / 'war3map.wts').read_text(encoding='utf-8')
        self.assertEqual(release['author'], 'RJE, miRaculix, Cptbeefheart & OH.noes')
        self.assertIn(release['author'], strings)
        self.assertTrue(release['contributors'])
        self.assertIn('{contributors}', release['credits'])
        self.assertIn("miRaculix' special brew", strings)
        self.assertIn("miRaculix' Amulet of Power", strings)
        recipes = (folder / 'objects' / 'war3mapSkin.w3t.txt').read_text(encoding='utf-8')
        self.assertNotIn("RJE's Amulet", recipes)
