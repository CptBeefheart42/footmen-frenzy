"""799X's bases: the troop each one sends, the upgrades it offers and what a race switch costs."""
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

PROJECT = ROOT / 'projects' / '799x'
FIRST_BASE = 'hbar'
# Race -> its bases from tier 1 to tier 5.
BASES = {
    'Human': ('h00W', 'h00G', 'h00V', 'h013', 'h00O'),
    'Orc': ('h00H', 'h00C', 'h003', 'h00M', 'h011'),
    'Night Elf': ('h002', 'h00D', 'h00J', 'h00L', 'h00X'),
    'Undead': ('h00Z', 'h00B', 'h00I', 'h00N', 'h012'),
    'Elintian': ('u00B', 'n01N', 'e00G', 'h016', 'h017'),
}
# Tier -> gold for switching to another race's base of the same tier.
SWITCH_GOLD = {1: 250, 2: 300, 3: 400, 4: 500, 5: 1000}


def numbered(script: str, array: str, value: str) -> dict[int, str]:
    """The fixed-index assignments of a script array: index -> the part of the value that `value` captures."""
    return {int(index): found for index, found in re.findall(rf'set {array}\[(\d+)\]={value}', script)}


class BaseUpgradesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.script = (PROJECT / 'src' / 'war3map.j').read_text(encoding='utf-8', errors='surrogateescape')
        types = numbered(cls.script, 'udg_base_type', r"'(\w{4})'")
        troops = numbered(cls.script, 'udg_base_troop', r'(\d+)')
        cls.troop = {code: int(troops[index]) for index, code in types.items()}
        cls.normal = {(tier, race): code for race, codes in BASES.items() for tier, code in enumerate(codes, 1)}
        cls.switch = {place: twin for place, code in cls.normal.items() for twin, troop in cls.troop.items()
                      if twin != code and troop == cls.troop[code]}
        cls.units = {row.code: {cell.field: cell.value for cell in row.cells}
                     for row in read(PROJECT / 'objects' / 'war3map.w3u.txt')}

    def offers(self, code: str) -> set[str]:
        """The buildings base `code` can upgrade to."""
        return set(self.units[code]['uupt'].split(','))

    def test_every_race_and_tier_has_a_base_and_a_switch_base(self):
        self.assertEqual(len(self.troop), 51)
        self.assertEqual(self.switch.keys(), self.normal.keys())
        self.assertEqual(self.troop.keys(), {FIRST_BASE, *self.normal.values(), *self.switch.values()})

    def test_a_troop_has_one_entry(self):
        units = numbered(self.script, 'udg_spawn_unit', r"'(\w{4})'")
        self.assertEqual(sorted(units), list(range(26)))
        self.assertEqual(len(set(units.values())), 26)
        self.assertEqual(set(self.troop.values()), set(units))

    def test_the_first_base_offers_every_race(self):
        self.assertEqual(self.offers(FIRST_BASE), {code for (tier, _), code in self.normal.items() if tier == 1})

    def test_a_base_offers_its_next_tier_and_the_other_races_of_its_tier(self):
        for (tier, race), switch in self.switch.items():
            next_tier = {self.normal[tier + 1, race]} if tier < 5 else set()
            others = {self.switch[tier, other] for other in BASES.keys() - {race}}
            for base in (self.normal[tier, race], switch):
                with self.subTest(base=base, race=race, tier=tier):
                    self.assertEqual(self.offers(base), next_tier | others)

    def test_a_race_switch_costs_the_same_for_every_race(self):
        for (tier, race), base in self.switch.items():
            with self.subTest(base=base, race=race, tier=tier):
                self.assertEqual(self.units[base]['ugol'], SWITCH_GOLD[tier])


if __name__ == '__main__':
    unittest.main()
