"""Check the actual object tables as well as the roster simulation."""
from pathlib import Path
import re
import json
import unittest


class ExcludedHeroesTest(unittest.TestCase):
    def test_definitions_and_spawns(self):
        for family in ('799x', 'solo'):
            project = Path(__file__).resolve().parents[1] / 'projects' / family
            script = (project / 'src/war3map.j').read_text(encoding='utf8')
            config = json.loads((project / 'project.json').read_text(encoding='utf8'))
            self.assertTrue({'war3map.wct', 'war3map.wtg'} <= set(config['drop_entries']))
            self.assertIn('war3mapImported/Veigar.mdx', config['drop_entries'])
            self.assertNotIn('Spells/TwistedFate/Chains.blp', config['drop_entries'])
            ids = set()
            for path in (project / 'objects').glob('*.txt'):
                ids.update(re.findall(r'^\[(\w{4})\b', path.read_text(encoding='utf8'), re.M))
            for code in ('HTf1', 'HDk1', 'HVg1', 'O00G', 'n02T'):
                self.assertNotIn(code, ids)
                self.assertNotIn(code, (project / 'src/war3mapMisc.txt').read_text())
                self.assertNotRegex(script, rf"(?:Create\w*Unit|hero_type\[)[^\n]*'{code}'")
            self.assertFalse(any(i.startswith(('ADk', 'AVg', 'ATf')) and i not in ('ATfd','ATfe') for i in ids))
            self.assertTrue({'E00F', 'U002', 'H043', 'ATfd', 'HGr1', 'A07C', 'A0EK'} <= ids)
            self.assertIn("udg_hero_type[51]='HGr1'", script)
            self.assertIn('call TFP_InitTrig_FFDP_DarkPassage()', script)
            self.assertIn('function TFP_FFDP_Plant ', script)
