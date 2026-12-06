"""Check the shared rollback against the agreed damage rolls and the 799W reference snapshot."""
import json
from pathlib import Path
import unittest
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read


class SharedCombatTest(unittest.TestCase):
    def test_spells_match_the_reference_and_chain_keeps_its_buff(self):
        wanted = json.loads((ROOT / 'tests/common/shared_balance.json').read_text())
        for family in ('799x', 'solo'):
            folder = ROOT / 'projects' / family / 'objects'
            values = {}
            for name in ('war3map.w3a.txt', 'war3mapSkin.w3a.txt'):
                for row in read(folder / name):
                    for cell in row.cells:
                        values[row.code, cell.field, cell.level] = cell.value
            self.assertEqual(values['Ad5f', 'amsp', 0], 1200)
            self.assertEqual([values['A0U6', 'Hbz2', i] for i in range(1,4)], [50,75,85])
            script = (folder.parent / 'src/war3map.j').read_text(encoding='utf8')
            for rule in ('INT_base[71]=15', 'STR_inc[71]=1.8', 'INT_inc[71]=1.7'):
                self.assertIn('udg_hero_' + rule, script)
            for spell, fields in wanted.items():
                for field, ranks in fields.items():
                    for rank, expected in ranks.items():
                        with self.subTest(family=family, spell=spell, field=field, rank=rank):
                            self.assertAlmostEqual(values[spell, field, int(rank)], expected, places=4)
            self.assertEqual([values['AOcl', 'Ocl1', rank] for rank in (4, 5, 6)], [275, 350, 580])
            self.assertEqual([round(100 * values['A0CT', 'Ocr4', rank]) for rank in range(1, 7)],
                             [10, 20, 25, 30, 40, 50])
            self.assertEqual([values['A003', 'Wrs1', rank] for rank in range(1, 7)],
                             [80, 100, 145, 175, 225, 275])

    def test_each_production_switch_is_present_in_both_rosters(self):
        for family in ('799x', 'solo'):
            folder = ROOT / 'projects' / family / 'objects'
            units = {r.code: {c.field: c.value for c in r.cells}
                     for r in read(folder / 'war3map.w3u.txt')}
            for first, second, switch in [('h00Z', 'h02O', 'AXT0'), ('h00L', 'h02K', 'AXT1'),
                                          ('h013', 'h041', 'AXT2'), ('h00C', 'h024', 'AXT3'),
                                          ('e00G', 'e013', 'AXT4')]:
                for base in (first, second):
                    self.assertIn(switch, units[base]['uabi'].split(','))
            self.assertEqual(units['H04Y']['uhab'], 'A0M2,AWsZ,AWsX,ANtm')
            for code, minimum, maximum in [('n04X', 43, 45), ('ugho', 37, 39), ('ogru', 38, 40)]:
                row = units[code]
                self.assertEqual(row['ubba'] + row['ubdi'], minimum)
                self.assertEqual(row['ubba'] + row['ubdi'] * row['ubsi'], maximum)
