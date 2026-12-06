"""Check Witch Doctor's playable ward kit in both league maps."""
from pathlib import Path
import re
import unittest


PROJECTS = Path(__file__).resolve().parents[1] / 'projects'


def records(path):
    """Read the fields used by the ward tests from the editable object export."""
    result = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        header = re.fullmatch(r'\[(\w+)(?: : \w+)?\]', line)
        if header:
            fields = result.setdefault(header[1], {})
        else:
            cell = re.match(r'^(\w+(?:\.\d+\.\d+)?) (?:int|unreal|string) = ("[^"]*"|[^ ]+)', line)
            if cell:
                fields[cell[1]] = cell[2].strip('"')
    return result


class WitchDoctorTest(unittest.TestCase):
    """Follow Witch Doctor and each spell rank to its summons, auras, stats and hotkeys."""

    def test_hero_registration_and_stats(self):
        for project in (PROJECTS/'799x', PROJECTS/'solo'):
            with self.subTest(project=project):
                objects = project / 'objects'
                units = records(objects/'war3map.w3u.txt')
                unit_skin = records(objects/'war3mapSkin.w3u.txt')
                hero = units['H04Y']
                self.assertEqual(hero['uagi'], '24')
                self.assertEqual(hero['uint'], '16')
                self.assertEqual(hero['uagp'], '1.75')
                self.assertEqual(hero['uinp'], '2.25')
                self.assertEqual(hero['umvs'], '360')
                self.assertEqual(hero['ua1c'], '1.9')
                self.assertEqual(hero['uabi'], 'AInv')
                utub = unit_skin['H04Y']['utub']
                for label in ('Serpent Ward (Z)', 'Sentry Ward (X)', 'Healing Ward (C)', 'Transmute (V)'):
                    self.assertIn(label, utub)
                script = (project / 'src' / 'war3map.j').read_text(encoding='utf-8', errors='replace')
                self.assertIn("'H04Y'", script)
                disabled = re.search(r'function MF_HeroDisabled\b.*?endfunction', script, re.S)
                if disabled:
                    self.assertNotIn("'H04Y'", disabled.group(0))

    def test_wards(self):
        for project in (PROJECTS/'799x', PROJECTS/'solo'):
            with self.subTest(project=project):
                objects = project / 'objects'
                units = records(objects/'war3map.w3u.txt')
                unit_skin = records(objects/'war3mapSkin.w3u.txt')
                abilities = records(objects/'war3map.w3a.txt')
                skin = records(objects/'war3mapSkin.w3a.txt')
                heal, serpent, sentry, ultimate = units['H04Y']['uhab'].split(',')
                self.assertEqual(ultimate, 'ANtm')
                for slot, code in enumerate((serpent, sentry, heal)):
                    spell, button = abilities[code], skin[code]
                    self.assertEqual(spell['alev.0.0'], '6')
                    self.assertEqual(spell['alsk.0.0'], '3')
                    self.assertEqual(button['ahky.0.0'], 'ZXC'[slot])
                    self.assertEqual(button['arhk.0.0'], 'QWE'[slot])
                    self.assertEqual((button['abpx.0.0'], button['abpy.0.0']), (str(slot), '2'))
                    self.assertEqual((button['arpx.0.0'], button['arpy.0.0']), (str(slot), '0'))
                    arut = button['arut.0.0']
                    self.assertLessEqual(len(arut), 1023)
                    self.assertNotIn('magic', arut.lower())
                    for rank in range(1, 7):
                        tip = button[f'aub1.{rank}.0']
                        self.assertLessEqual(len(tip), 1023)
                        self.assertNotIn('magic', tip.lower())
                        self.assertIn('Duration: '+spell[f'adur.{rank}.0']+' seconds', tip)
                        self.assertIn('Cooldown: '+spell[f'acdn.{rank}.0']+' seconds', tip)
                        # WC3 3.0: ranks 5+ must carry explicit mana, duration, range and buff.
                        self.assertGreater(int(spell[f'amcs.{rank}.0']), 0)
                        self.assertEqual(spell[f'ahdu.{rank}.0'], spell[f'adur.{rank}.0'])
                        if rank >= 2 or code == sentry:
                            self.assertGreater(int(spell[f'aran.{rank}.0']), 0)
                        if rank >= 5:
                            self.assertTrue(spell.get(f'abuf.{rank}.0'))
                        if code == heal:
                            ward = spell[f'hwdu.{rank}.0']
                            self.assertEqual(int(units[ward]['uhpm']), 50)
                            aura = units[ward]['uabi']
                            self.assertEqual(unit_skin[ward]['uabs'], aura)
                            self.assertEqual(abilities[aura]['Oar2.1.2'], '1')
                            self.assertEqual(abilities[aura]['aare.1.0'], '500')
                            self.assertEqual(abilities[aura]['abuf.1.0'], 'Boar')
                            targets = set(abilities[aura]['atar.1.0'].split(','))
                            self.assertTrue({'ground', 'air', 'organic', 'friend'}.issubset(targets))
                            rate = float(abilities[aura]['Oar1.1.1']) * 100
                            self.assertAlmostEqual(rate, (1, 1.5, 3, 3.8, 4.5, 5)[rank-1])
                            self.assertIn(f'|cff86e99d{rate:g}%|r', tip)
                        elif code == sentry:
                            ward = spell[f'hwdu.{rank}.0']
                            hp = (50, 100, 125, 175, 200, 250)[rank-1]
                            self.assertEqual(int(units[ward]['uhpm']), hp)
                            self.assertIn(f'{hp} HP', tip)
                            self.assertEqual(units[ward]['usid'], '600')
                            self.assertEqual(units[ward]['usin'], '600')
                            ward_abis = units[ward]['uabi'].split(',')
                            self.assertIn('Adt1', ward_abis)
                            self.assertIn('ATCL', ward_abis)
                            self.assertNotIn('Agho', ward_abis)
                            self.assertEqual(unit_skin[ward]['uabs'], units[ward]['uabi'])
                        else:
                            ward_id = spell[f'Hwe1.{rank}.0']
                            unit = units[ward_id]
                            base = int(unit['ua1b'])
                            # The stock level-one Serpent Ward rolls one three-sided die.
                            dice = int(unit.get('ua1d', '1'))
                            sides = int(unit.get('ua1s', '3'))
                            self.assertIn(f'|cffff8979{base+dice}-{base+dice*sides}|r', tip)
                            self.assertIn('Summons '+spell[f'Hwe2.{rank}.1']+' ', tip)
                            self.assertIn('air', unit['ua1g'].split(','))
                            self.assertIn('ground', unit['ua1g'].split(','))
                            if ward_id != 'osp1':
                                expected = {
                                    'ows2': (150, 1, 725),
                                    'ows3': (175, 2, 750),
                                    'ows4': (225, 2, 800),
                                }[ward_id]
                                self.assertEqual(
                                    (int(unit['uhpm']), int(unit['udef']), int(unit['ua1r'])),
                                    expected,
                                )
                                self.assertEqual(unit['ua1c'], '1.3')
                                self.assertIn('ACmi', unit['uabi'].split(','))
                                self.assertEqual(unit_skin[ward_id]['uabs'], unit['uabi'])

    def test_transmute(self):
        for project in (PROJECTS/'799x', PROJECTS/'solo'):
            with self.subTest(project=project):
                abilities = records(project / 'objects' / 'war3map.w3a.txt')
                hotkeys = (project / 'hotkeys.csv').read_text(encoding='utf-8').splitlines()
                tm = abilities['ANtm']
                self.assertEqual(tm['alev.0.0'], '3')
                self.assertEqual(tm['alsk.0.0'], '5')
                self.assertEqual([tm[f'acdn.{r}.0'] for r in (1, 2, 3)], ['145', '130', '120'])
                self.assertEqual([tm[f'aran.{r}.0'] for r in (1, 2, 3)], ['450', '450', '450'])
                self.assertEqual([tm[f'Ntm1.{r}.1'] for r in (1, 2, 3)], ['1.2', '1.25', '1.3'])
                self.assertEqual([tm[f'Ntm3.{r}.3'] for r in (1, 2, 3)], ['6', '7', '8'])
                self.assertEqual(tm['amcs.1.0'], '175')
                self.assertEqual(tm['amcs.3.0'], '225')
                for rank in (1, 2, 3):
                    targets = set(tm[f'atar.{rank}.0'].split(','))
                    self.assertTrue({'enemies', 'nonhero', 'nonancient'}.issubset(targets))
                self.assertIn('A,ANtm,ahky,V', hotkeys)
                self.assertIn('A,ANtm,arhk,R', hotkeys)
