"""Retiring fixtures must preserve live summons and the objects used to morph the Alchemist."""
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RETIRED = json.loads((ROOT / "tests/retired_summons.json").read_text(encoding="utf8"))


class SummonCleanupTest(unittest.TestCase):
    def test_removed_units_have_no_remaining_runtime_consumers(self):
        for family, retired in RETIRED.items():
            project = ROOT / "projects" / family
            # Include decimal and hexadecimal FourCC spellings used by generated JASS.
            tokens = {token for uid in retired for number in [int.from_bytes(uid.encode(), "big")]
                      for token in (uid, str(number), f"${number:08X}", f"0x{number:08x}")}
            sources = [*(project / "objects").glob("*.txt"), *(project / "src").rglob("*.j"),
                       *(project / "addons").rglob("*.j"), *(ROOT / "shared").rglob("*.j"),
                       *(ROOT / "league").rglob("*.j"), ROOT / "data/spawns.csv", ROOT / "data/object_overrides.csv"]
            for file in sources:
                with self.subTest(family=family, file=file.name):
                    found = set(re.findall(r"\$?\w+", file.read_text(encoding="utf8"), re.ASCII))
                    self.assertFalse(tokens & found, sorted(tokens & found))

    def test_chemical_rage_and_live_summons_remain(self):
        for family in RETIRED:
            obj = ROOT / "projects" / family / "objects"
            units = (obj / "war3map.w3u.txt").read_text(encoding="utf8")
            spells = (obj / "war3map.w3a.txt").read_text(encoding="utf8")
            rage = spells.split("[ANcr]\n", 1)[1].split("\n[", 1)[0]
            with self.subTest(family=family):
                for uid in ("N01C", "Nalm", "Nal2", "Nal3", "N01G", "N01H", "N01I", "n055", "n05L"):
                    self.assertRegex(units, rf"(?m)^\[{uid}(?: : \w+)?\]")
                self.assertIn("alev.0.0 int = 6", rage)
                for level, form in enumerate(("N01G", "N01H", "N01I"), 4):
                    self.assertIn(f'Emeu.{level}.0 string = "{form}"', rage)
                self.assertEqual("[h044 :" in units, family == "solo")
