"""799X hero selection without paging: every hero has a fixed button, and no tavern puts two heroes on one button.

Single Draft offers each team one hero per category: categories 1-11 in the Hero Tavern, the carries 12-18 with
Random Hero in the Carry Tavern. All Pick spreads every enabled hero over nine taverns, one hero per button and
tavern (Tavern_StockAllPick). Both need each category on its own cell, read here from the map's real object data and script.
"""
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools' / 'ff'))

import hotkeys  # noqa: E402
from repo import ROOT, project  # noqa: E402

GRID = ('QWER', 'ASDF', 'ZXCV')
AP_TAVERNS = 9
RANDOM = 'hTRZ'


def function_body(script: str, name: str) -> str:
    """The text of JASS function `name` in `script`."""
    start = script.index(f'function {name} takes')
    return script[start:script.index('endfunction', start)]


class Roster:
    """The 799X heroes as the map script sees them: unit codes by roster number, categories, disabled heroes."""

    def __init__(self):
        self.script = (ROOT / 'projects' / '799x' / 'src' / 'war3map.j').read_text(encoding='utf-8').replace('\r', '')
        numbers = (ROOT / 'shared' / 'hero-numbers' / 'functions.j').read_text(encoding='utf-8')
        self.codes = {int(n): code for n, code in re.findall(r"udg_hero_type\[(\d+)\]='(\w{4})'", numbers)}
        self.category: dict[str, int] = {}
        for n, cat in re.findall(r'^set udg_hero_category\[(\d+)\]=(\d+)', self.script, re.M):
            code = self.codes.get(int(n))
            if code:
                self.category.setdefault(code, int(cat))
        self.disabled = set(re.findall(r"id == '(\w{4})'", function_body(self.script, 'MF_HeroDisabled')))
        self.cells = self._draft_cells()

    def _draft_cells(self) -> dict[int, int]:
        """Category -> cell (x + 4*y) as Tavern_Cell returns it."""
        body = function_body(self.script, 'Tavern_Cell')
        cells = {}
        for condition, cell in re.findall(r'if (.*?) then\s+return (\d+)', body):
            for cat in re.findall(r'category == (\d+)', condition):
                cells[int(cat)] = int(cell)
        return cells

    def enabled(self, guardian: bool) -> list[str]:
        """The heroes All Pick sells, in roster order (Guardian only when the build switches it on)."""
        return [code for _, code in sorted(self.codes.items())
                if code in self.category and (code not in self.disabled or (code == 'H043' and guardian))]


class TavernLayoutTest(unittest.TestCase):
    """The cells and hotkeys of the heroes in 799X's object data."""

    @classmethod
    def setUpClass(cls):
        cls.roster = Roster()
        proj = project('799x')
        strings = hotkeys.read_strings(proj.folder / 'src' / 'war3map.wts')
        cls.units = hotkeys.merged(proj, 'w3u', strings)

    def cell_of(self, code: str) -> int:
        unit = self.units[code]
        return int(unit['ubpx']) + 4 * int(unit['ubpy'])

    def test_no_page_button(self):
        self.assertNotIn('hTNP', self.units, 'the Next page unit is gone')
        self.assertNotIn("'hTNP'", self.roster.script)
        for tavern in ('nTDP', 'nTDC'):
            self.assertEqual(self.units[tavern].get('useu'), '', f'{tavern} sells only what the script stocks')

    def test_every_hero_sits_on_its_category_cell_with_the_grid_hotkey(self):
        for code in self.roster.enabled(guardian=True):
            unit = self.units[code]
            self.assertIn('ubpx', unit, code)
            self.assertIn('ubpy', unit, code)
            self.assertEqual(self.cell_of(code), self.roster.cells[self.roster.category[code]], code)
            self.assertEqual(unit.get('uhot'), GRID[int(unit['ubpy'])][int(unit['ubpx'])], code)

    def test_single_draft_taverns_have_no_clash(self):
        hero_tavern = [self.roster.cells[c] for c in range(1, 12)]
        carry_tavern = [self.roster.cells[c] for c in range(12, 19)] + [self.cell_of(RANDOM)]
        self.assertEqual(len(set(hero_tavern)), 11, 'Hero Tavern: one cell per category')
        self.assertEqual(len(set(carry_tavern)), 8, 'Carry Tavern: one cell per carry category and Random Hero')
        self.assertEqual(self.units[RANDOM].get('uhot'), 'Z')

    def test_all_pick_fits_nine_taverns(self):
        for guardian in (False, True):
            load = Counter(self.roster.cells[self.roster.category[code]] for code in self.roster.enabled(guardian))
            self.assertLessEqual(max(load.values()), AP_TAVERNS, f'guardian={guardian}: {sorted(load.items())}')
            self.assertLess(load[self.cell_of(RANDOM)], AP_TAVERNS, 'the last tavern keeps Random Hero\'s cell free')


class HeroPriceTest(unittest.TestCase):
    """A tavern purchase is only a click: the picking core removes the sold hero and gives the real one, refunding
    nothing. That holds only while no hero (and not Random Hero) costs gold or lumber."""

    def test_heroes_cost_no_gold_or_lumber(self):
        proj = project('799x')
        units = hotkeys.merged(proj, 'w3u', hotkeys.read_strings(proj.folder / 'src' / 'war3map.wts'))
        roster = Roster()
        for code in roster.enabled(guardian=True) + [RANDOM]:
            with self.subTest(hero=code):
                self.assertEqual(int(units[code].get('ugol', 0) or 0), 0, 'gold')
                self.assertEqual(int(units[code].get('ulum', 0) or 0), 0, 'lumber')


class FairPoolTest(unittest.TestCase):
    """Single Draft's pools are dealt by the picking core's shuffle (HeroPick_DealPools), never by Blizzard's
    GetRandomSubGroup, which favours the last hero of a group and the team that draws first."""

    def test_start_sd_deals_with_the_core(self):
        script = Roster().script
        body = function_body(script, 'Trig_Start_SD_Actions')
        self.assertIn('HeroPick_DealPools()', body)
        self.assertNotIn('GetRandomSubGroup', body)
        for name in re.findall(r'^function (HeroPick_\w+|Tavern_\w+) takes', script, re.M):
            self.assertNotIn('GetRandomSubGroup', function_body(script, name), name)


class TavernReachTest(unittest.TestCase):
    """Single Draft's Hero and Carry Taverns sell only to a unit standing right next to them, as RC6's SD tavern."""

    REACH = 200.0

    @staticmethod
    def activation_radius(text: str, code: str) -> float:
        """The level-1 Activation Radius (Neu1) of ability `code` in the object text of war3map.w3a.txt."""
        block = re.search(rf'^\[{code}\b[^\n]*\n(.*?)(?=^\[|\Z)', text, re.M | re.S)
        return float(re.search(r'^Neu1\.1\.1 unreal = ([\d.]+)', block.group(1), re.M).group(1))

    def test_draft_taverns_reach_200(self):
        proj = project('799x')
        units = hotkeys.merged(proj, 'w3u', hotkeys.read_strings(proj.folder / 'src' / 'war3map.wts'))
        abilities = (proj.folder / 'objects' / 'war3map.w3a.txt').read_text(encoding='utf-8')
        for code in ('nTDP', 'nTDC', 'n02I'):
            with self.subTest(tavern=code):
                self.assertIn('A05T', units[code]['uabi'].split(';'))
                self.assertNotIn('Ane2', units[code]['uabi'].split(';'))
        self.assertEqual(self.activation_radius(abilities, 'A05T'), self.REACH)


class TavernLookTest(unittest.TestCase):
    """The Hero and the Carry Tavern look like 7.9.9W-rc6's Single Draft tavern; the wisps that buy there take no room."""

    LOOK = {'umdl': r'buildings\other\PowerGenerator\PowerGenerator.mdl', 'usca': 0.6, 'ussc': 2.5,
            'uubs': '', 'ushb': '', 'uabs': ''}

    def setUp(self):
        proj = project('799x')
        self.units = hotkeys.merged(proj, 'w3u', hotkeys.read_strings(proj.folder / 'src' / 'war3map.wts'))

    def test_both_taverns_have_the_rc6_look(self):
        for code in ('nTDP', 'nTDC'):
            for field, value in self.LOOK.items():
                with self.subTest(tavern=code, field=field):
                    self.assertEqual(type(value)(self.units[code][field]), value)

    def test_the_wisp_has_no_collision_size(self):
        self.assertEqual(float(self.units['eTWP']['ucol']), 0.0)


if __name__ == '__main__':
    unittest.main()
