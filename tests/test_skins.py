"""The skin shop of 799X as data: its skins, pictures and owners fit together. What the shop does in a game is tested by
the simulation (799x_skins) and the real client (e2e settings)."""
import dataclasses
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))

import build  # noqa: E402
import repo  # noqa: E402
import skin_owners  # noqa: E402

PROJECT = ROOT / 'projects' / '799x'
SOURCES = {path.name[:3]: re.sub(r'(?m)^\s*//.*$', '', path.read_text(encoding='utf-8'))
           for path in sorted((PROJECT / 'addons').glob('52*-skins*.j'))}
LATER = 'FF_SK_LATER'
SKIN = re.compile(r'call FF_SK_Skin\((\w+), (\d+), "([^"]+)", "([^"]+)", (\w+)\)')
VEIL = re.compile(r'call FF_SK_Veil\((\d+), "([^"]+)", "(\w+)", (\w+)\)')
GROUP = re.compile(r'set (\w+) = FF_SK_Group\("(\w+)", "([^"]+)"\)')


def styles() -> list[str]:
    """The styles of veils that can be drawn, in the order of their numbers."""
    return re.findall(r'call FF_VL_AddStyle\("([^"]+)"', SOURCES['52e'])


def groups() -> dict[str, str]:
    """The groups of people skins are for: the constant in the code -> the name in the shop."""
    return {constant: name for constant, _, name in GROUP.findall(SOURCES['52a'])}


def skins() -> list[tuple[str, int, str, str, str]]:
    """Every skin: kind, number, name, picture, the constant of its group, 0 for everybody or LATER."""
    body = SOURCES['52a'].split('function FF_SK_Skins ')[1].split('endfunction')[0]
    found = [(kind, int(number), name, picture.replace('\\\\', '/'), group) for kind, number, name, picture, group in SKIN.findall(body)]
    return found + [('FF_SK_VEILS', int(number), name, f'war3mapImported/{picture}.blp', group)
                    for number, name, picture, group in VEIL.findall(body)]


class ListTest(unittest.TestCase):
    """The lists of 52a-skins-list.j."""

    def test_every_line_is_read(self):
        body = SOURCES['52a'].split('function FF_SK_Skins ')[1].split('endfunction')[0]
        self.assertEqual(len(skins()), body.count('call '))

    def test_every_veil_is_listed_once(self):
        numbers = [number for kind, number, *_ in skins() if kind == 'FF_SK_VEILS']
        self.assertEqual(sorted(numbers), list(range(len(styles()) + 1)))

    def test_names_fit_on_a_tile(self):
        for name in [name for _, _, name, _, _ in skins()] + list(groups().values()):
            self.assertLessEqual(len(name), 16, name)

    def test_the_map_has_every_picture(self):
        listed = json.loads((PROJECT / 'binaries.json').read_text(encoding='utf-8'))
        own = [picture for _, _, _, picture, _ in skins() if picture.startswith('war3mapImported/')]
        self.assertEqual([picture for picture in own if picture not in listed], [])
        self.assertEqual(len(own), len(set(own)), 'two skins share a picture')

    def test_every_kind_starts_with_nothing_for_everybody(self):
        """Without it a player could not take a skin of that kind off again."""
        for kind in {kind for kind, *_ in skins()}:
            self.assertEqual([group for k, number, _, _, group in skins() if k == kind and number == 0], ['0'], kind)

    def test_every_group_has_a_skin(self):
        self.assertEqual({group for *_, group in skins()} - {'0', LATER}, set(groups()))


class OwnersTest(unittest.TestCase):
    """The list of owners: the project's own for test maps, the league's for a release."""

    def setUp(self):
        self.project = repo.project('799x')
        self.keys = skin_owners.groups(self.project.addons)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.list = Path(folder.name) / 'skin-owners.json'

    def write(self, text) -> Path:
        """A list as the league's website answers it."""
        self.list.write_text(text if isinstance(text, str) else json.dumps({'groups': text}), encoding='utf-8')
        return self.list

    def addon(self) -> str:
        """The addon a release gets that was handed this list."""
        return build.generated_addons(dataclasses.replace(self.project, league_owners=self.list))[skin_owners.ADDON]

    def test_the_groups_of_the_map(self):
        self.assertEqual(self.keys, [key for _, key, _ in GROUP.findall(SOURCES['52a'])])
        self.assertTrue(self.keys)

    def test_a_test_map_gets_the_list_of_the_project(self):
        owners = skin_owners.read(self.project.skin_owners, self.keys)
        self.assertEqual(build.generated_addons(self.project)[skin_owners.ADDON], skin_owners.addon(owners))

    def test_a_release_gets_the_list_of_the_league_and_nothing_else(self):
        self.write({key: [f'Owner{number}#1234', f'홍길동#{number}1234'] for number, key in enumerate(self.keys, 1)})
        text = self.addon()
        expected = [tag for number in range(1, len(self.keys) + 1) for tag in (f'Owner{number}#1234', f'홍길동#{number}1234')]
        self.assertEqual(re.findall(r'battletag\[\d+\] = "([^"]+)"', text), expected)
        self.assertEqual(re.findall(r'group\[\d+\] = "([^"]+)"', text), [key for key in self.keys for _ in range(2)])
        self.assertIn(f'FF_OW_COUNT = {2 * len(self.keys)}\n', text)

    def test_a_group_the_map_does_not_know_is_left_out(self):
        self.write({**{key: ['Owner#1234'] for key in self.keys}, 'cup_winner': ['Later#1234']})
        self.assertNotIn('Later', self.addon())

    def test_no_map_without_every_owner(self):
        """A release stops instead of taking people's skins away."""
        good = {key: ['Owner#1234'] for key in self.keys}
        first = self.keys[0]
        for what, text in (('an error page', '<html>502</html>'), ('another answer', '{"detail": "Not Found"}'), ('a bare list', '[]'),
                           ('a group is missing', {key: good[key] for key in self.keys[1:]}), ('a group is empty', {**good, first: []}),
                           ('no battletag', {**good, first: ['Owner']}), ('no text', {**good, first: [7]}),
                           ('script code', {**good, first: ['Owner#1234"\ncall DoNothing()//']})):
            with self.subTest(what):
                self.write(text)
                with self.assertRaises(build.BuildError):
                    self.addon()

    def test_the_release_workflow_hands_over_the_list(self):
        workflow = (ROOT / '.github' / 'workflows' / 'release.yml').read_text(encoding='utf-8')
        fetched = re.search(r'curl -sSf .*/skin_owners" -o "(\S+)"', workflow)
        self.assertIsNotNone(fetched)
        self.assertIn(f'--skin-owners "{fetched[1]}"', workflow[fetched.end():])


class StructureTest(unittest.TestCase):
    """The files keep to their jobs, so a new skin or kind stays a matter of a few lines."""

    def test_only_the_list_names_skins_and_groups(self):
        names = {name for _, _, name, _, _ in skins()} | set(groups()) | set(groups().values())
        for file in SOURCES.keys() - {'52a'}:
            self.assertEqual([name for name in names if f'"{name}"' in SOURCES[file]], [], file)

    def test_only_the_choice_and_the_file_send(self):
        self.assertEqual({file for file, text in SOURCES.items() if 'BlzSendSyncData' in text}, {'52c', '52d'})

    def test_what_is_worn_never_reads_the_own_file(self):
        """What the files hold differs from computer to computer; what heroes wear must be the same on all."""
        self.assertEqual({file for file, text in SOURCES.items() if 'FF_SO_mine' in text}, set())
        self.assertEqual({file for file, text in SOURCES.items() if re.search('FF_SF_(now|kept)', text)}, {'52d'})


if __name__ == '__main__':
    unittest.main()
