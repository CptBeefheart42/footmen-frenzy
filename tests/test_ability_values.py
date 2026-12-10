"""Ability values the league maps must keep: agreed balance values, read from the maps' real object data."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools' / 'ff'))

import objectdata  # noqa: E402

OBJECTS = Path(__file__).resolve().parents[1] / 'projects'


def levels(project: str, code: str, field: str, pointer: int = 0) -> dict[int, float]:
    """The stored values of one ability field by level.

    Args:
        project: The map project, `799x` or `solo`.
        code: The ability id, e.g. `A08W`.
        field: The field id, e.g. `acdn`.
        pointer: The data pointer of the field (1 for `DataA`, 0 for the common fields).

    Returns:
        Level to value, for the levels the map stores; a level missing here falls back to the stock value in game.
    """
    records = objectdata.read(OBJECTS / project / 'objects' / 'war3map.w3a.txt')
    record = next(r for r in records if r.code == code)
    return {c.level: c.value for c in record.cells if c.field == field and c.pointer == pointer}


class AbilityValuesTest(unittest.TestCase):
    """Each check names the ability, the field and its values from level 1 up."""

    def assertLevels(self, project, code, field, expected, pointer=0):
        got = levels(project, code, field, pointer)
        self.assertEqual([got.get(level) for level in range(1, len(expected) + 1)], expected,
                         f'{project} {code} {field}')

    def test_soviet_sniper_keeps_its_rc6_values(self):
        # Golovu Shot: cooldown and mana cost per level
        self.assertLevels('799x', 'A08W', 'acdn', [220, 210, 200])
        self.assertLevels('799x', 'A08W', 'amcs', [150, 175, 200])
        self.assertLevels('799x', 'A08W', 'aran', [1300, 1300, 1300])
        # Reposition: invisibility, backstab damage, transition time and the speed buff it leaves behind
        self.assertLevels('799x', 'AREW', 'adur', [15, 16, 18, 19, 20, 23])
        self.assertLevels('799x', 'AREW', 'ahdu', [15, 16, 18, 19, 20, 23])
        self.assertLevels('799x', 'AREW', 'Owk3', [75, 150, 200, 250, 300, 350], pointer=3)
        self.assertLevels('799x', 'AREW', 'Owk1', [0, 0, 0, 0, 0, 0], pointer=1)
        self.assertLevels('799x', 'ARPA', 'ahdu', [7, 8, 9, 10, 11, 12])

    def test_dark_binding_keeps_its_rc6_range_and_roots(self):
        # Sylvanus's Dark Binding (A03B): RC6 cast range, the longer 12 s cooldown
        self.assertLevels('799x', 'A03B', 'aran', [775, 800, 825, 850, 875, 900])
        self.assertLevels('799x', 'A03B', 'acdn', [12, 12, 12, 12, 12, 12])
        # The roots its dummy casts on every enemy in the area (A02A): damage, area, and no cooldown or mana cost
        # at any level, so one dummy roots them all
        self.assertLevels('799x', 'A02A', 'Eer1', [55, 70, 85, 110, 125, 130], pointer=1)
        self.assertLevels('799x', 'A02A', 'aare', [125, 125, 125, 125, 125, 125])
        self.assertLevels('799x', 'A02A', 'acdn', [0, 0, 0, 0, 0, 0])
        self.assertLevels('799x', 'A02A', 'amcs', [0, 0, 0, 0, 0, 0])

    def test_no_level_between_others_falls_back_to_stock(self):
        # A level stored on both sides but not itself reads the stock value in game: Legal Research's cooldown,
        # Holy Dog Aura's armor and Entangling Roots' range each had such a gap at level 4 or 2
        self.assertLevels('799x', 'A08Y', 'acdn', [9, 8, 7, 6, 6, 6])
        self.assertLevels('799x', 'A0CA', 'Had1', [2.5, 3.5, 5, 7, 8, 10], pointer=1)
        self.assertLevels('799x', 'AEer', 'aran', [650, 700, 750, 800, 850, 875])
        for project in ('799x', 'solo'):
            for code, field, pointer in (('A08Y', 'acdn', 0), ('AEer', 'aran', 0)):
                stored = levels(project, code, field, pointer)
                with self.subTest(project=project, code=code, field=field):
                    self.assertEqual(sorted(stored), list(range(1, max(stored) + 1)))


if __name__ == '__main__':
    unittest.main()
