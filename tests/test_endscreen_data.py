"""799X's end screen: what its addons write down about the map and the font templates matches the real files."""
from pathlib import Path
import json
import re
import struct
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / 'tools' / 'ff'), str(ROOT / 'tools'), str(ROOT / 'tools' / 'endscreen'), str(ROOT / 'tools' / 'hoard')]
import make_hoard
import make_skin
from objectdata import read
from observer_minimap import to_blp

PROJECT = ROOT / 'projects' / '799x'
ADDONS = PROJECT / 'addons'
IMPORTED = ADDONS / 'imports' / 'war3mapImported'
PAGES = sorted(path.name for path in ADDONS.glob('49d*.j'))


def source(name: str) -> str:
    return (ADDONS / name).read_text(encoding='utf-8')


def objects(kind: str) -> dict[str, dict[str, object]]:
    """Id -> field -> first value of all objects of one kind (`q`: upgrades, `u`: units), both data files together."""
    found = {}
    for name in (f'war3map.w3{kind}.txt', f'war3mapSkin.w3{kind}.txt'):
        for record in read(PROJECT / 'objects' / name):
            for cell in record.cells:
                found.setdefault(record.code, {}).setdefault(cell.field, cell.value)
    return found


class MatchLogTest(unittest.TestCase):
    """The prices and bases of the match log (46-matchlog.j)."""

    def test_upgrades_cost_what_the_map_asks(self):
        listed = re.findall(r"FF_ML_PriceUpgrade\('(\w{4})', (\d+), (\d+)\)", source('46-matchlog.j'))
        upgrades = objects('q')
        self.assertGreater(len(listed), 20)
        for code, first, step in listed:
            with self.subTest(code):
                data = upgrades.get(code, {})
                self.assertEqual(int(first), data.get('gglb', int(first)))
                self.assertEqual(int(step), data.get('gglm', int(step)))

    def test_bases_cost_what_the_map_asks(self):
        """Every base a player can turn theirs into, also the ones of another race."""
        script = (PROJECT / 'src' / 'war3map.j').read_text(encoding='utf-8')
        first, *others = re.findall(r"set udg_base_type\[\d+\]\s*=\s*'(\w{4})'", script)
        units = objects('u')
        self.assertEqual(first, 'hbar', 'the base everybody starts with')
        self.assertGreater(len(others), 40)
        self.assertEqual(self.prices('FF_ML_BASES'), {code: units[code]['ugol'] for code in others})

    def test_items_cost_what_the_shops_ask(self):
        """Every item of the shops; an item without a price in the map's data has the one of Warcraft III."""
        listed, items = self.prices('FF_ML_BUYS'), objects('t')
        sold = {code for goods in re.findall(r"FF_UL_Sells\('\w{4}', \"([^\"]*)\"", source('48-unlock.j')) for code in goods.split(',') if code}
        asked = {code: items[code]['igol'] for code in sold | set(listed) if items.get(code, {}).get('igol')}
        self.assertGreater(len(asked), 90)
        self.assertEqual({code: listed.get(code) for code in asked}, asked)
        free = {code for code in sold if items.get(code, {}).get('igol') == 0}
        # the shop's data names I032, but there is no such item
        self.assertEqual(sold - set(listed) - free, {'I032'}, 'sold without a price in the list')

    @staticmethod
    def prices(kind: str) -> dict[str, int]:
        """Code -> gold of one list of prices (FF_ML_BASES, FF_ML_BUYS)."""
        return {code: int(gold) for code, gold in re.findall(rf"{kind}, '(\w{{4}})', (\d+)\)", source('46-matchlog.j'))}

    def test_every_troop_has_a_base_with_its_model(self):
        looks = re.findall(r'FF_ML_Look\((\d+), "([\w ]+)", (\d), "([^"]+)"', source('46-matchlog.j'))
        self.assertEqual([int(row[0]) for row in looks], list(range(26)))
        script = (PROJECT / 'src' / 'war3map.j').read_text(encoding='utf-8')
        types = {int(i): code for i, code in re.findall(r"set udg_base_type\[(\d+)\]\s*=\s*'(\w{4})'", script)}
        troops = {int(i): int(troop) for i, troop in re.findall(r'set udg_base_troop\[(\d+)\]\s*=\s*(\d+)', script)}
        units = objects('u')
        models = {}
        for i, code in types.items():
            model = units.get(code, {}).get('umdl')
            if model:
                models.setdefault(troops.get(i, 0), set()).add(self.plain(model))
        self.assertGreater(len(models), 15)
        for number, _, _, model in looks:
            if int(number) in models:
                with self.subTest(troop=number):
                    self.assertIn(self.plain(model), models[int(number)])

    @staticmethod
    def plain(model: str) -> str:
        """A model's path without the differences the game does not care about."""
        return model.replace('\\\\', '\\').lower().removesuffix('.mdl').removesuffix('.mdx')


class FramesTest(unittest.TestCase):
    """The font templates and pictures the pages use."""

    def test_every_text_has_its_template(self):
        used = set()
        for name in ('49c-winners.j', *PAGES):
            used |= set(re.findall(r'"((?:Head|Body|Bold)\d+)"', source(name)))
        there = set(re.findall(r'^Frame "TEXT" "FFEnd(\w+)"', (IMPORTED / 'FFEnd.fdf').read_text(encoding='utf-8'), re.M))
        self.assertGreater(len(used), 15)
        self.assertEqual(used, there)

    def test_the_list_of_template_files_ends_with_an_empty_line(self):
        self.assertRegex((IMPORTED / 'FFEnd.toc').read_bytes(), rb'\Awar3mapImported\\FFEnd\.fdf\r?\n\r?\n')

    def test_every_font_and_colour_is_in_the_map(self):
        text = ''.join(source(name) for name in ('49a-frames.j', '49c-winners.j', *PAGES))
        text += (IMPORTED / 'FFEnd.fdf').read_text(encoding='utf-8')
        used = {name.lower() for name in re.findall(r'war3mapImported\\{1,2}(ff\w+\.(?:blp|ttf))', text)}
        used |= {f'{edge}{colour}.blp' for edge in ('ffup', 'ffdn') for colour in ['ink'] + [f'{i:02}' for i in range(12)]}
        used |= {f'ffmedal{place}.blp' for place in (1, 2, 3)}
        listed = json.loads((PROJECT / 'binaries.json').read_text(encoding='utf-8'))
        names = json.dumps(listed).lower()
        self.assertGreater(len(used), 10)
        self.assertEqual({name for name in used if name not in names}, set())


class SceneTest(unittest.TestCase):
    """What can surround the winners."""

    def test_every_scene_has_its_files_and_can_be_chosen(self):
        listed = json.loads((PROJECT / 'binaries.json').read_text(encoding='utf-8'))
        chosen = set(re.findall(r'name == "(\w+)"', source('49c-winners.j').split('function FF_WN_ChooseScene')[1].split('endfunction')[0]))
        self.assertEqual(chosen, set(make_hoard.SCENES))
        for name in chosen:
            for file in (f'ff{name}.mdx', f'ff{name}sky.blp'):
                self.assertIn(f'war3mapImported/{file}', listed)

    def test_the_setting_names_a_scene(self):
        settings = json.loads((PROJECT / 'project.json').read_text(encoding='utf-8'))['settings']
        self.assertIn(settings['winners']['scene'], make_hoard.SCENES)


class SkinTest(unittest.TestCase):
    """The pictures of tools/endscreen/make_skin.py."""

    def test_a_slope_is_filled_above_its_line_only(self):
        for falling, inside, outside in ((True, (60, 4), (4, 60)), (False, (4, 4), (60, 60))):
            with self.subTest(falling=falling):
                picture = make_skin.slope((255, 3, 3), falling)
                self.assertEqual(picture.getpixel(inside), (255, 3, 3, 255))
                self.assertEqual(picture.getpixel(outside)[3], 0)

    def test_a_picture_with_holes_keeps_them_in_the_texture(self):
        data = to_blp(make_skin.slope((255, 3, 3), falling=True))
        alpha_bits, width, height, kind = struct.unpack_from('<4I', data, 8)
        offset, size = struct.unpack_from('<I', data, 28)[0], struct.unpack_from('<I', data, 28 + 64)[0]
        self.assertEqual((alpha_bits, width, height, kind, size), (8, 64, 64, 4, 2 * 64 * 64))
        alpha = data[offset + 64 * 64:offset + size]
        self.assertEqual((alpha[4 * 64 + 60], alpha[60 * 64 + 4]), (255, 0))


if __name__ == '__main__':
    unittest.main()
