"""Verify the ported overnight hero kits, balance parity, and Solo init wiring."""
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read


def fields(path):
    return {obj.code: {(c.field, c.level): c.value for c in obj.cells} for obj in read(path)}


class OvernightHeroKits(unittest.TestCase):
    def test_akama_spell_and_dummy_ranks(self):
        for family in ('799x', 'solo'):
            with self.subTest(map=family):
                folder = ROOT / 'projects' / family / 'objects'
                heroes = fields(folder / 'war3map.w3u.txt')
                spells = fields(folder / 'war3map.w3a.txt')
                self.assertEqual(heroes['E00Z']['uhab', 0].split(',')[-1], 'AkSv')
                self.assertEqual(spells['AkSv']['alev', 0], 3)
                self.assertIn('hkRv', heroes)
                for rank, radius in enumerate((500, 600, 700), 1):
                    self.assertEqual(spells['AkSi']['aare', rank], radius)
                    self.assertAlmostEqual(spells['AkSi']['ahdu', rank], 1.10)

    def test_cat_has_drunken_haze_in_the_old_cleave_slot(self):
        for family in ('799x', 'solo'):
            with self.subTest(map=family):
                folder = ROOT / 'projects' / family / 'objects'
                heroes = fields(folder / 'war3map.w3u.txt')
                spells = fields(folder / 'war3map.w3a.txt')
                self.assertEqual(heroes['E00U']['uhab', 0].split(',')[2], 'AChz')
                self.assertEqual(spells['AChz']['alev', 0], 6)

    def test_gragas_and_guldan_kits_match_on_both_maps(self):
        for family in ('799x', 'solo'):
            with self.subTest(map=family):
                folder = ROOT / 'projects' / family / 'objects'
                units = fields(folder / 'war3map.w3u.txt')
                spells = fields(folder / 'war3map.w3a.txt')

                self.assertEqual(units['HGr1']['uhab', 0], 'AGr1,AGr2,AGr3,AGr4')
                self.assertEqual((units['HGr1']['ustr', 0], units['HGr1']['uagi', 0], units['HGr1']['uint', 0]),
                                 (22, 18, 17))
                for code in ('AGr1', 'AGr2', 'AGr3', 'AGr4', 'GFbf', 'GF01', 'GF02', 'GF03', 'GF04', 'GF05', 'GF06'):
                    self.assertIn(code, spells)
                self.assertIn('hor3', units)

                self.assertEqual(units['HOr1']['uhab', 0], 'AOz1,AOz2,AOz3,AOz4')
                self.assertEqual((units['HOr1']['ustr', 0], units['HOr1']['uagi', 0], units['HOr1']['uint', 0]),
                                 (17, 17, 22))
                for code in ('AOz1', 'AOz2', 'AOz3', 'AOz4'):
                    self.assertIn(code, spells)

    def test_guardian_and_shere_khan_object_parity(self):
        for family in ('799x', 'solo'):
            with self.subTest(map=family):
                folder = ROOT / 'projects' / family / 'objects'
                units = fields(folder / 'war3map.w3u.txt')
                spells = fields(folder / 'war3map.w3a.txt')

                self.assertEqual(units['H043']['uhab', 0], 'A0DL,AFg1,ATfd,AZd1')
                self.assertEqual(spells['ATfd']['alev', 0], 6)
                self.assertIn('hGpy', units)

                self.assertEqual(units['O00X']['uhab', 0], 'A019,A0CT,A0DG,A062')
                self.assertEqual((units['O00X']['ustr', 0], units['O00X']['uagi', 0]), (17, 19))
                self.assertEqual([spells['A0CT']['Ocr2', r] for r in range(1, 7)],
                                 [2.0, 2.5, 3.0, 4.0, 5.0, 6.0])

    def test_solo_init_order_wires_hero_handlers_after_init_custom_triggers(self):
        script = (ROOT / 'projects/solo/src/war3map.j').read_text(encoding='utf-8')
        init_custom = script.split('function InitCustomTriggers takes nothing returns nothing', 1)[1].split('endfunction', 1)[0]
        main_body = script.split('function main takes nothing returns nothing', 1)[1].split('endfunction', 1)[0]

        self.assertNotIn('call InitAkamaDrain()', init_custom)
        self.assertNotIn('call AKV_Init()', init_custom)

        ordered = [
            'call InitCustomTriggers()',
            'call InitAkamaDrain()',
            'call AKV_Init()',
            'call InitTrig_HERO_Blooddancer_Ancient_Ritual()',
            'call InitTrig_HERO_Chaos_Bark()',
            'call InitTrig_HERO_Dark_Ranger_Mass_Charm()',
            'call RunInitializationTriggers()',
            'call OM_Init()',
            'call FS_Init()',
        ]
        positions = [main_body.find(call) for call in ordered]
        for call, pos in zip(ordered, positions):
            self.assertNotEqual(pos, -1, f'Missing {call} in Solo main()')
        self.assertEqual(positions, sorted(positions), 'Solo main() init order regressed')
        self.assertIsNone(re.search(r'\budg_FFCH_Mode\b', script))
