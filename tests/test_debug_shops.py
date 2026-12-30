"""799X's debug mode fills every shop: its list of shops and goods (48-unlock.j) matches the object data."""
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))
from objectdata import read

PROJECT = ROOT / 'projects' / '799x'
# Units on a shop's shelf that only turn its page.
PAGES = {'h02U', 'h02V', 'h037', 'h038'}


def sold(field: str) -> dict[str, list[str]]:
    """Shop -> the ids it sells according to one field of its object data (`usei`: items, `useu`: units)."""
    goods = {}
    for name in ('war3map.w3u.txt', 'war3mapSkin.w3u.txt'):
        for record in read(PROJECT / 'objects' / name):
            for cell in record.cells:
                if cell.field == field and cell.value:
                    goods[record.code] = [code for code in cell.value.split(',') if code not in PAGES]
    return goods


def listed() -> dict[str, tuple[list[str], list[str]]]:
    """Shop -> its items and creeps in debug mode's list."""
    source = (PROJECT / 'addons' / '48-unlock.j').read_text(encoding='utf-8')
    rows = re.findall(r"FF_UL_Sells\('(\w{4})', \"([\w,]*)\", \"([\w,]*)\"\)", source)
    return {shop: tuple([code for code in goods.split(',') if code] for goods in (items, creeps))
            for shop, items, creeps in rows}


class DebugShopsTest(unittest.TestCase):
    """Debug mode's list of shops."""

    def test_every_shop_on_the_map_with_all_its_goods(self):
        script = (PROJECT / 'src' / 'war3map.j').read_text(encoding='utf-8')
        created = set(re.findall(r"CreateUnit\w*\([^\n]*'(\w{4})'", script))
        items, creeps = sold('usei'), sold('useu')
        expected = {shop: (items.get(shop, []), creeps.get(shop, [])) for shop in created & (items.keys() | creeps.keys())}
        self.assertGreater(len(expected), 10)
        self.assertEqual(listed(), expected)


if __name__ == '__main__':
    unittest.main()
