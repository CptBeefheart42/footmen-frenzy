"""The Settings menu of 799X as code: its list of options, the format document, the parts of the code that may touch
files and the network, and the keys of the hero skills. What the menu does in a game is tested by the simulation
(799x_settings_*) and the real client (e2e settings)."""
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / 'tools' / 'ff'), str(ROOT)]

import hotkeys  # noqa: E402
import info_texts  # noqa: E402
import item_targets  # noqa: E402
import skill_keys  # noqa: E402
from repo import projects  # noqa: E402
from tests.e2e.check_settings import CHOSEN, GREY_PAGES, open_pages, page_key  # noqa: E402

PROJECT = projects()['799x']
SOURCES = {path.name.split('-')[0]: path.read_text(encoding='utf-8') for path in sorted(PROJECT.addons.glob('51*-settings*.j'))}
SHOP = {path.name[:3]: path.read_text(encoding='utf-8') for path in sorted(PROJECT.addons.glob('52*-skins*.j'))}
CLICKS = (ROOT / 'tests' / 'e2e' / 'addons' / 'settings' / '60-e2e-settings.j').read_text(encoding='utf-8')
DOC = (ROOT / 'docs' / 'settings-format.md').read_text(encoding='utf-8')
ANY_KEY = 'a key'


def code(text: str) -> str:
    """JASS without its comments."""
    return re.sub(r'(?m)^\s*//.*$|(?<=\s)//.*$', '', text)


def options() -> dict[str, tuple[str, str, bool]]:
    """The options of FF_SO_Init: name -> standard value, allowed values, whether every game knows it."""
    body = code(SOURCES['51b']).split('function FF_SO_Init ')[1]
    found = {}
    for name, count, standard, values, shared in re.findall(
            r'FF_SO_Add\("([\w.]+)"( \+ I2S\(i\))?, ("[^"]*"|\w+), ("[^"]*"|\w+), (true|false)\)', body):
        entry = ('none' if standard == 'FF_KN_NONE' else standard.strip('"'),
                 ANY_KEY if values == 'FF_SO_ANY_KEY' else values.strip('"'), shared == 'true')
        names = [f'{name}{i}' for i in range(1, 5 if name.endswith('skill') else 7)] if count else [name]
        found.update(dict.fromkeys(names, entry))
    return found


def documented() -> dict[str, tuple[str, str, bool]]:
    """The same from the table of docs/settings-format.md."""
    found = {}
    for row in re.findall(r'(?m)^\| (`[a-z]+\.[^|]+) \| (.*) \|$', DOC):
        names = re.findall(r'`([\w.]+)`', row[0])
        cells = [c.replace('\0', '|') for c in row[1].replace('\\|', '\0').split(' | ')]
        entry = (cells[0].strip('`'), cells[1].strip('`'), cells[-1] == 'every game')
        if len(names) == 2:
            stem, last = names[0][:-1], int(names[1][-1])
            names = [f'{stem}{i}' for i in range(1, last + 1)]
        found.update(dict.fromkeys(names, entry))
    return found


class OptionsTest(unittest.TestCase):
    """The list of options is the documented one, and every option can be reached and is tried in the real game."""

    def test_the_document_lists_exactly_the_options(self):
        self.assertEqual(len(options()), 21)
        self.assertEqual(documented(), options())

    def test_names_and_values_fit_into_the_file(self):
        for name, (standard, values, _) in options().items():
            self.assertRegex(name, r'^[a-z]+\.[a-z]+\d?$')
            if '..' in values:
                low, high = map(int, values.split('..'))
                self.assertTrue(low <= int(standard) <= high, name)
            elif values != ANY_KEY:
                self.assertRegex(values, r'^[a-z0-9]+(\|[a-z0-9]+)+$')
                self.assertIn(standard, values.split('|'))

    def test_every_option_has_a_control(self):
        pages = code(SOURCES['51h'] + SOURCES['51i'] + SOURCES['51k'] + ''.join(SHOP.values()))
        for constant in re.findall(r'set (FF_SO_[A-Z_]+) = FF_SO_Add', SOURCES['51b']):
            self.assertRegex(pages, rf'(FF_SC_List|FF_SC_Check|FF_HP_Row)\((page, )?{constant}\b|FF_SK_Kind\("[^"]+", {constant}\)', constant)
        self.assertEqual(pages.count('FF_HP_Row(page, FF_SO_HERO_KEYS'), 2, 'skills and items')

    def test_each_choice_has_a_word(self):
        """A drop-down has one label for each value, and there are entries enough."""
        names = dict(re.findall(r'set (FF_SO_[A-Z_]+) = FF_SO_Add\("([\w.]+)"', SOURCES['51b']))
        entries = int(re.search(r'FF_SC_ENTRIES = (\d+)', SOURCES['51g'])[1])
        for constant, labels in re.findall(r'FF_SC_List\((\w+), "([^"]+)"', SOURCES['51h'] + SOURCES['51k']):
            values = options()[names[constant]][1].split('|')
            self.assertEqual(len(labels.split('|')), len(values), constant)
            self.assertLessEqual(len(values), entries, constant)

    def test_every_release_has_its_files_played_back(self):
        """tests/data/player-files/<release>/ is worth nothing while the scenario does not load it."""
        scenario = (ROOT / 'tests' / 'simulation' / 'scenarios' / '799x_settings_old_files.lua').read_text(encoding='utf-8')
        folders = [folder.name for folder in (ROOT / 'tests' / 'data' / 'player-files').iterdir()]
        self.assertEqual(sorted(folders), sorted(re.findall(r'folder = "([^"]+)"', scenario)))

    def test_the_real_client_tries_every_option(self):
        known = options()
        self.assertEqual(sorted(known), sorted(CHOSEN), 'the e2e scenario settings (tests/e2e/check_settings.py)')
        for name, value in CHOSEN.items():
            self.assertNotEqual(value, known[name][0], f'{name}: its standard value proves nothing')


class WordsTest(unittest.TestCase):
    """What the menu says is short, and true."""
    COLOUR = re.compile(r'\|c[0-9a-fA-F]{8}|\|r')

    def test_labels_are_short(self):
        pages = code(SOURCES['51f'] + SOURCES['51h'] + SOURCES['51k'])
        labels = re.findall(r'FF_UI_(?:Text|Button)\("\w+", [^"\n]*(?:FF_UI_GREY \+ )?"([^"]+)"', pages)
        labels += re.findall(r'FF_UI_(?:Page\(\w+, "\w+", |NavHead\([^"\n]*|Window\()"([^"]+)"', pages)
        labels += [word for row in re.findall(r'FF_SC_List\(\w+, "([^"]+)"', pages) for word in row.split('|')]
        self.assertGreater(len(labels), 25)
        for label in labels:
            self.assertLessEqual(len(self.COLOUR.sub('', label)), 26, label)

    def test_the_commands_exist_and_take_one_short_line_each(self):
        script = (PROJECT.src / 'war3map.j').read_text(encoding='utf-8')
        script += (ROOT / 'league' / '30-observercamera.j').read_text(encoding='utf-8')
        text = self.COLOUR.sub('', hotkeys.read_strings(PROJECT.src / 'war3map.wts')[711])
        rows = [row.split(' » ') for row in text.splitlines() if row]
        self.assertGreater(len(rows), 10)
        for name, what in rows:
            self.assertLessEqual(len(what), 32, name)
            if name.startswith('-'):
                self.assertIn(f'"{name.split()[0]}', script, name)
            else:
                self.assertIn(name, ('F2', 'F3', 'F8', 'F9'))


class PagesTest(unittest.TestCase):
    """Every page has its switch in project.json and is opened in the real game."""

    def test_switches(self):
        pages = re.findall(r'FF_UI_Page\(FF_SM_window, "\w+", "([^"]+)", FF_CFG_MENU_PAGES_(\w+)\)', SOURCES['51k'])
        pages.append(('Hotkeys', 'HOTKEYS'))
        switches = json.loads((PROJECT.folder / 'project.json').read_text(encoding='utf-8'))['settings']['menu']['pages']
        self.assertEqual(sorted(name.lower() for _, name in pages), sorted(switches))
        ready = {name for name, on in switches.items() if on}
        self.assertEqual({label for label, name in pages if name.lower() in ready}, set(open_pages('hotkeys' in ready)), 'pages in the e2e check')
        self.assertEqual({label for label, _ in pages}, {*open_pages(True), *GREY_PAGES})

    def test_the_real_client_clicks_where_the_pages_stand(self):
        """The client test clicks at fixed heights; a page more or another order moves the buttons."""
        clicked = dict(re.findall(r'label == "([^"]+)" then\s+set y = (\d+)', CLICKS))
        top = int(re.search(r'FF_UI_navY\[window\] = (\d+)', SOURCES['51f']).group(1))
        for head, label in re.findall(r'FF_UI_(?:NavHead\(FF_SM_window, "([^"]+)|Page\(FF_SM_window, "\w+", "([^"]+))', SOURCES['51k']):
            if label:
                self.assertEqual(int(clicked.get(label, 140)), top + 20, label)
            top += 26 if head else 42

    def test_the_real_client_clicks_where_the_options_stand(self):
        """The same for the lists and the check box of the pages: a row more or less moves the ones below."""
        rows = re.findall(r'FF_SC_List\(FF_SO_\w+, "[^"]+", page, 464, (\d+)\)', SOURCES['51h'] + SOURCES['51k'])
        self.assertEqual(set(re.findall(r'FF_E2E_SePick\((\d+), ', CLICKS)), set(rows))
        box = re.search(r'FF_SC_Check\(FF_SO_POOL_MENU, page, 464, (\d+)\)', SOURCES['51h']).group(1)
        self.assertIn(f'FF_E2E_SeTapPage(482, {int(box) + 18})', CLICKS)

    def test_the_counting_names_a_page_after_its_label(self):
        pages = re.findall(r'FF_UI_Page\(FF_SM_window, "(\w+)", "([^"]+)"', SOURCES['51k'])
        self.assertEqual([f'page.{name}' for name, _ in pages], [page_key(label) for _, label in pages])

    def test_no_page_shows_the_name_of_a_text(self):
        """The game does not look up TRIGSTR_ texts for frames: players would read "TRIGSTR_711"."""
        addons = ''.join(code(path.read_text(encoding='utf-8')) for path in PROJECT.addons.glob('*.j'))
        self.assertNotIn('TRIGSTR_', addons)
        texts = info_texts.pages(PROJECT)
        self.assertIn('|cffffff00F8|r » open the skins', texts['Commands'])
        self.assertIn(PROJECT.release.author, ''.join(texts['Credits']))
        strings = re.findall(r'"((?:[^"\\]|\\.)*)"', info_texts.addon(PROJECT).split('function', 1)[1])
        self.assertEqual(len(strings), sum(map(len, texts.values())))
        self.assertLessEqual(max(len(text.encode()) for text in strings), 1023)

    def test_functions_called_by_name_exist(self):
        """ExecuteFunc with a name nobody has stops the map without a word."""
        sources = ''.join(code(path.read_text(encoding='utf-8')) for path in [*PROJECT.addons.glob('*.j'), *(ROOT / 'league').glob('*.j')])
        called = re.findall(r'ExecuteFunc\("(\w+)"\)', sources + (PROJECT.addons / 'anchors.txt').read_text(encoding='utf-8'))
        self.assertGreater(len(called), 5)
        self.assertEqual(set(called) - set(re.findall(r'(?m)^function (\w+) ', sources)), set())


class StructureTest(unittest.TestCase):
    """Files and the network are touched in one place each, so a page can't lose or leak a choice by itself."""

    def users(self, pattern: str) -> set[str]:
        """The source files whose code matches."""
        return {name for name, text in SOURCES.items() if re.search(pattern, code(text))}

    def test_every_player_file_has_an_ending(self):
        """Warcraft III neither writes nor reads a file whose name has none, and says nothing."""
        script = (PROJECT.src / 'war3map.j').read_text(encoding='utf-8') + code(SOURCES['51c'])
        names = set(re.findall(r'\bFileIO_(?:Read|Write)\("?([\w.]+)', script)) - {'filename'}
        constants = dict(re.findall(r'constant string (\w+) *= *"([^"]*)"', script))
        files = {constants.get(name, name) for name in names}
        self.assertEqual(files, {'ff-settings.txt', 'ff-config.txt', 'FFR_Zoom.txt', 'FF799X_Hotkeys.pld'})
        for name in files:
            self.assertRegex(name, r'^[\w-]+\.\w+$')

    def test_only_the_store_touches_the_players_files(self):
        self.assertEqual(self.users(r'\bFileIO_|\bFF_Config(Read|Save)\b'), {'51c'})

    def test_only_sharing_choosing_a_key_items_and_counting_send(self):
        self.assertEqual(self.users(r'\bBlzSendSyncData\b'), {'51e', '51g', '51m', '51n'})

    def test_only_the_counting_writes_a_file_for_the_bot(self):
        self.assertEqual(self.users(r'\bPreload(Gen\w+)?\('), {'51n'})

    def test_own_choices_decide_nothing_in_the_game(self):
        """FF_SO_mine differs from computer to computer: what choices do in the game must read FF_SO_Of."""
        self.assertNotRegex(code(SOURCES['51d']), r'\bFF_SO_mine\b')


class SkillKeysTest(unittest.TestCase):
    """The map presses the key the game has for a skill. `ff check` compares every hero with the finished map; here the
    keys the map's own data stores, and what the comparison reports."""

    def test_stored_keys(self):
        strings = hotkeys.read_strings(PROJECT.src / 'war3map.wts')
        abilities = hotkeys.merged(PROJECT, 'w3a', strings)
        others, checked = skill_keys.listed(PROJECT.addons), 0
        self.assertEqual(len(others), 15)
        for unit in hotkeys.merged(PROJECT, 'w3u', strings).values():
            for code in unit.get('uhab', '').split(';'):
                cells = abilities.get(code, {})
                if cells.get('ahky') and 'abpx' in cells:
                    skill = skill_keys.Skill(code, int(cells['abpx']), int(cells.get('abpy', '2')), cells['ahky'].upper())
                    self.assertEqual(skill_keys.pressed(skill, others)[1], skill.key, code)
                    checked += 1
        self.assertGreater(checked, 80)

    def test_what_is_reported(self):
        skill, other = skill_keys.Skill, skill_keys.Listed
        known = {'H001': [skill('AAAA', 0, 2, 'Z'), skill('BBBB', 1, 2, 'T'), skill('CCCC', 3, 2, 'V'), skill('DDDD', 3, 2, 'C'),
                          skill('EEEE', 0, 0, 'X')]}
        found = skill_keys.mismatches(known, {'BBBB': other('T', -1), 'ZZZZ': other('Q', -1)})
        self.assertEqual([line.split(': 51o')[0] for line in found], [
            "DDDD: the game's key is C, the map presses V", "EEEE: the game's key is X, the map presses none",
            'H001: CCCC and DDDD are both skill 4', 'ZZZZ: no hero has this skill'])
        fixed = {'BBBB': other('T', -1), 'DDDD': other('C', 2), 'EEEE': other('X', 1)}
        self.assertEqual(skill_keys.mismatches(known, fixed), ['H001: BBBB and EEEE are both skill 2: ' + skill_keys.ADDON])


class LayoutFileTest(unittest.TestCase):
    """FFSettings.fdf: the game reports a mistake in it only in its log, and then drops the rest of the file."""
    TEXT = re.sub(r'(?m)//.*$', '', (PROJECT.addons / 'imports' / 'war3mapImported' / 'FFSettings.fdf').read_text('utf-8'))

    def test_templates_build_on_earlier_ones_of_the_same_file(self):
        """The game does not find its own templates from a map's file."""
        known, built = set(), 0
        for kind, name, parent in re.findall(
                r'(?m)^\s*(Frame|String|Texture) (?:"[A-Z]+" )?"(\w+)"(?: INHERITS (?:WITHCHILDREN )?"(\w+)")?', self.TEXT):
            if parent:
                self.assertIn((kind, parent), known, f'{name} builds on {parent}')
                built += 1
            known.add((kind, name))
        self.assertGreater(built, 20)
        self.assertEqual(self.TEXT.count('{'), self.TEXT.count('}'))

    def test_every_template_the_menu_uses_is_there(self):
        source = code(''.join((SOURCES | SHOP).values()))
        inner = set(re.findall(r'BlzGetFrameByName\("(FF\w+)"', source))
        self.assertEqual(inner - set(re.findall(r'(?m)^\s+Frame "[A-Z]+" "(\w+)"', self.TEXT)), set(), 'frames inside a template')
        used = set(re.findall(r'"(FF[A-Z][A-Za-z]+)"', source)) - set(re.findall(r'BlzCreateFrameByType\("FRAME", "(\w+)"', source)) - inner
        top = set(re.findall(r'(?m)^Frame "[A-Z]+" "(\w+)"', self.TEXT))
        self.assertGreater(len(used), 10)
        self.assertEqual(used - top, set())
        self.assertEqual(set(re.findall(r'BlzCreate(?:Simple)?Frame\("(\w+)"', source)) - top, {'EscMenuBackdrop'})


class ItemTargetsTest(unittest.TestCase):
    """Items the player's own key aims first. `ff check` compares the list with the finished map."""

    def test_what_is_reported(self):
        def item(code, *abilities):
            return {'id': code, 'group': 'items', 'name': code, 'linked_fields': [{'field': 'iabi', 'ids': list(abilities)}]}
        catalog = {'objects': {'items/I001': item('I001', 'A001', 'AItp'), 'items/I002': item('I002', 'AIh2', 'A002'),
                               'abilities/A001': {'group': 'abilities', 'parent': 'AIbk'},
                               'abilities/A002': {'group': 'abilities', 'parent': 'AIh1'}}}
        needed = item_targets.aimed(catalog)
        self.assertEqual(needed, {'I001': 'I001'})
        self.assertEqual(item_targets.mismatches(needed, {'I002'}), [
            f'I001: I001 needs a target, but {item_targets.ADDON} does not list it'])
        self.assertEqual(item_targets.mismatches(needed, {'I001'}), [])

    def test_the_maps_own_items(self):
        """Every item the map itself changed, by the base of its abilities in the map's data."""
        strings = hotkeys.read_strings(PROJECT.src / 'war3map.wts')
        known = item_targets.listed(PROJECT.addons)
        bases = dict(re.findall(r'(?m)^\[(\w{4})(?: : (\w{4}))?\]', (PROJECT.objects / 'war3map.w3a.txt').read_text('utf-8')))
        found = {code for code, cells in hotkeys.merged(PROJECT, 'w3t', strings).items()
                 if any((bases.get(ability) or ability) in item_targets.AIMED_BASES
                        for ability in re.split('[,;]', cells.get('iabi', '')))}
        self.assertGreater(len(found), 10)
        self.assertEqual(found - known, set())


if __name__ == '__main__':
    unittest.main()
