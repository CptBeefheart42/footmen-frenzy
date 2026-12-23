"""799X's Undead and Orc Tier 1 bases spawn Burning Archers and Headhunters with the RC6 stats."""
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

PROJECT = ROOT / 'projects' / '799x'
MEDIUM = 1

# Spawn slot -> (unit, HP, armor, damage base, dice, sides, attack range): the 799X spawn table.
SLOTS = {
    17: ('nskf', 550, 0, 36, 1, 3, 615),
    44: ('nskf', 550, 0, 36, 1, 3, 615),
    23: ('ohun', 540, 1, 24, 2, 3, 600),
    27: ('ohun', 540, 1, 24, 2, 3, 600),
}
BASES = {'h00Z': 'Burning Archer', 'h02O': 'Burning Archer', 'h00H': 'Headhunter', 'h023': 'Headhunter'}


def spawn_table(script: str, slot: int) -> dict[str, str]:
    """The `udg_spawn_unit` / `udg_unit_*` values the map's spawn table sets for one slot.

    Args:
        script: The map script.
        slot: The spawn slot.

    Returns:
        Each variable name (without `udg_`) mapped to its last value in the block that starts at the slot's
        `udg_spawn_unit` line.
    """
    start = script.index(f'set udg_spawn_unit[{slot}]=')
    end = script.index(f'set udg_unit_level[{slot}]=', start)
    return dict(re.findall(rf'set udg_(\w+)\[{slot}\]=(\S+)', script[start:end]))


def units(stem: str) -> dict[str, dict[str, object]]:
    """Every unit of one object-data file, as field -> value.

    Args:
        stem: `war3map` or `war3mapSkin`.

    Returns:
        Unit id mapped to its stored fields.
    """
    return {row.code: {c.field: c.value for c in row.cells}
            for row in read(PROJECT / 'objects' / f'{stem}.w3u.txt')}


class TierOneTroopsTest(unittest.TestCase):
    def test_spawn_table(self):
        script = (PROJECT / 'src/war3map.j').read_text(encoding='utf-8', errors='surrogateescape')
        for slot, (unit, hp, armor, damage, dice, sides, reach) in SLOTS.items():
            with self.subTest(slot=slot):
                row = spawn_table(script, slot)
                self.assertEqual(row['spawn_unit'], f"'{unit}'")
                self.assertEqual(int(row['unit_HP']), hp)
                self.assertEqual(int(row['unit_armor']), armor)
                self.assertEqual(int(row['unit_armor_type']), MEDIUM)
                self.assertEqual((int(row['unit_att_base']), int(row['unit_att_num_dice']),
                                  int(row['unit_att_dice_sides'])), (damage, dice, sides))
                self.assertEqual(int(row['unit_range']), reach)
        self.assertNotIn('FF_IsTierOne', script)

    def test_object_data(self):
        data = units('war3map')
        self.assertEqual(data['nskf']['udty'], 'medium')
        self.assertNotIn('ua1t', data['nskf'])
        self.assertEqual((data['nskf']['umpi'], data['nskf']['umpm']), (225, 250))
        self.assertNotIn('udty', data['ohun'])

    def test_base_tooltips(self):
        data = units('war3mapSkin')
        wts = (PROJECT / 'src/war3map.wts').read_text(encoding='utf-8', errors='replace')
        strings = {f'TRIGSTR_{m.group(1)}': m.group(2) for m in re.finditer(r'STRING\s+(\d+)[^{]*\{(.*?)\}', wts, re.S)}
        for base, troop in BASES.items():
            with self.subTest(base=base):
                tip = str(data[base]['utub'])
                tip = strings.get(tip, tip)
                self.assertIn(troop, tip)
                self.assertNotRegex(tip, 'Ghoul|Grunt')


if __name__ == '__main__':
    unittest.main()
