"""799X's end screen: what its addons write down about the map and the font templates matches the real files."""
from pathlib import Path
import json
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

PROJECT = ROOT / 'projects' / '799x'
ADDONS = PROJECT / 'addons'
IMPORTED = ADDONS / 'imports' / 'war3mapImported'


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
        listed = dict(re.findall(r"FF_ML_BASES, '(\w{4})', (\d+)\)", source('46-matchlog.j')))
        units = objects('u')
        self.assertGreater(len(listed), 20)
        self.assertEqual({code: int(gold) for code, gold in listed.items()}, {code: units[code]['ugol'] for code in listed})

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
        for name in ('49c-winners.j', '49d-endpages.j'):
            used |= set(re.findall(r'"((?:Head|Body|Bold)\d+)"', source(name)))
        there = set(re.findall(r'^Frame "TEXT" "FFEnd(\w+)"', (IMPORTED / 'FFEnd.fdf').read_text(encoding='utf-8'), re.M))
        self.assertGreater(len(used), 15)
        self.assertEqual(used, there)

    def test_the_list_of_template_files_ends_with_an_empty_line(self):
        self.assertRegex((IMPORTED / 'FFEnd.toc').read_bytes(), rb'\Awar3mapImported\\FFEnd\.fdf\r?\n\r?\n')

    def test_every_font_and_colour_is_in_the_map(self):
        text = source('49a-frames.j') + (IMPORTED / 'FFEnd.fdf').read_text(encoding='utf-8')
        used = {name.lower() for name in re.findall(r'war3mapImported\\{1,2}(ff\w+\.(?:blp|ttf))', text)}
        listed = json.loads((PROJECT / 'binaries.json').read_text(encoding='utf-8'))
        names = json.dumps(listed).lower()
        self.assertGreater(len(used), 10)
        self.assertEqual({name for name in used if name not in names}, set())


if __name__ == '__main__':
    unittest.main()
