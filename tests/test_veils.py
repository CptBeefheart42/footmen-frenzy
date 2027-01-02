"""The veils of 799X: every hero has a place to wear them, and the models are the ones tools/veil draws."""
import hashlib
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / 'tools'), str(ROOT / 'tools' / 'ff')]
from veil import make_veil  # noqa: E402

PROJECT = ROOT / 'projects' / '799x'
ADDON = (PROJECT / 'addons' / '52e-skins-veils.j').read_text(encoding='utf-8')
HEROES = (PROJECT / 'addons' / '52b-skins-heroes.j').read_text(encoding='utf-8')
PLACE = re.compile(r"call FF_VL_Place(Front)?\('(\w{4})', \"([\w ]+)\", (-?[\d.]+), ([\d.]+)\)")


def constant(name: str) -> float:
    """A number the addon has as a constant."""
    return float(re.search(rf'constant (?:real|integer) {name} = (-?[\d.]+)', ADDON)[1])


def binaries() -> dict[str, dict]:
    """The binary files 799X is built with."""
    return json.loads((PROJECT / 'binaries.json').read_text(encoding='utf-8'))


def roster() -> set[str]:
    """The unit codes of every hero a player can get."""
    numbers = (ROOT / 'shared' / 'hero-numbers' / 'functions.j').read_text(encoding='utf-8')
    return set(re.findall(r"udg_hero_type\[\d+\]='(\w{4})'", numbers))


def hero_shapes() -> set[str]:
    """The unit codes heroes change into: the alternate forms in the map's abilities that are heroes (capital letter)."""
    abilities = (PROJECT / 'objects' / 'war3map.w3a.txt').read_text(encoding='utf-8')
    return {code for code in re.findall(r'^Emeu\.\d+\.\d+ string = "(\w{4})"', abilities, re.M) if code[0].isupper()}


class PlaceTest(unittest.TestCase):
    """The table of where each hero wears its veil."""

    def setUp(self):
        self.places = {code: (point, float(high), float(size), bool(front)) for front, code, point, high, size in PLACE.findall(ADDON)}

    def test_every_hero_and_every_shape_has_one_place(self):
        self.assertEqual(roster() | hero_shapes(), (roster() | hero_shapes()) & set(self.places))
        self.assertEqual(len(PLACE.findall(ADDON)), len(self.places), 'a hero is listed twice')

    def test_every_shape_counts_as_its_hero(self):
        """A hero with its own skins keeps them in each shape its skills give it."""
        shapes = dict(re.findall(r"call FF_SK_Shape\('(\w{4})', '(\w{4})'\)", HEROES))
        self.assertEqual(hero_shapes() - roster() - set(shapes), set(), 'shapes without a hero')
        self.assertEqual(set(shapes.values()) - roster(), set(), 'heroes no player can get')
        self.assertEqual(set(shapes) & roster(), set(), 'a hero that counts as another one')

    def test_every_place_has_its_file_in_every_style(self):
        listed = binaries()
        for code, (point, high, size, front) in self.places.items():
            number = int((high / size - make_veil.LOW) / make_veil.STEP + .5) + make_veil.FRONT_FROM * front
            with self.subTest(hero=code):
                self.assertIn(point, ('head', 'head alternate', 'overhead'))
                self.assertGreaterEqual(high / size, make_veil.LOW - make_veil.STEP / 2)
                for style in make_veil.STYLES:
                    self.assertIn(f'war3mapImported/{style}{number}.mdx', listed)

    def test_the_addon_counts_the_files_as_the_tool_does(self):
        self.assertEqual(constant('FF_VL_LOW'), make_veil.LOW)
        self.assertEqual(constant('FF_VL_STEP'), make_veil.STEP)
        self.assertEqual(constant('FF_VL_FRONT'), make_veil.FRONT_FROM)
        self.assertEqual(re.findall(r'call FF_VL_AddStyle\("(\w+)"\)', ADDON), list(make_veil.STYLES))


class ModelTest(unittest.TestCase):
    """The models in the map."""

    def test_the_map_ships_what_the_tool_draws(self):
        listed = binaries()
        for name, data in make_veil.files().items():
            with self.subTest(file=name):
                self.assertEqual(listed[f'war3mapImported/{name}']['sha256'], hashlib.sha256(data).hexdigest())

    def test_a_taken_off_veil_is_gone_at_once(self):
        """The game plays a model's Death before it removes an effect, and without one it waits for the Stand to end."""
        self.assertEqual(make_veil.DEATH.name, 'Death')
        self.assertTrue(make_veil.DEATH.once)
        self.assertLess(make_veil.DEATH.end - make_veil.DEATH.start, 500)

    def test_a_veil_is_light_enough_for_twelve_heroes_and_their_illusions(self):
        for name, parts in make_veil.STYLES.items():
            with self.subTest(style=name):
                self.assertLess(sum(len(mesh.faces) // 3 for mesh in parts()), 1200)


if __name__ == '__main__':
    unittest.main()
