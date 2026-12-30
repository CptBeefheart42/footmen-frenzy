"""The minimap picture observers of 799X get: which part of the map it shows, and the picture the map ships."""
import importlib.util
import json
from pathlib import Path
import struct
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / 'tools'), str(ROOT / 'tools' / 'ff')]
import blobs
from observer_minimap import OBSERVER_MINIMAP, PLAYABLE, SIZE, Area, draw, to_blp

ENTRY = 'war3mapImported/ObserverMinimap.blp'
ADDONS = ROOT / 'projects' / '799x' / 'addons'
# Places of the 9v3 map (game coordinates) on solid ground and in its black areas or outside the map.
GROUND = {'centre': (0, -256), 'hero taverns': (-2700, -256), 'north-west base': (-2200, 2000),
          'south-east base': (2200, -2500), 'road south of the centre': (0, -1500)}
BLACK = {'south pit': (0, -2900), 'pit east of the taverns': (-1900, -256), 'north of the map': (0, 3300),
         'south of the map': (0, -3900), 'west of the map': (-3600, -256), 'east of the map': (3600, -256)}
BLACK_MAX = 20


def pixel_of(area: Area, x: float, y: float) -> tuple[int, int]:
    """The pixel (column, row) of a picture of `area` that shows a point."""
    return (int((x - area.left) / (area.right - area.left) * SIZE),
            int((area.top - y) / (area.top - area.bottom) * SIZE))


def read_blp(data: bytes) -> list[list[tuple[int, int, int]]]:
    """The largest picture in a 256-colour BLP1 texture: rows of (r, g, b)."""
    magic, compression, _, width, height, _, _ = struct.unpack('<4s6I', data[:28])
    if magic != b'BLP1' or compression != 1:
        raise ValueError('not a 256-colour BLP1 texture')
    offset, = struct.unpack('<I', data[28:32])
    palette = [(data[i + 2], data[i + 1], data[i]) for i in range(156, 156 + 1024, 4)]
    return [[palette[i] for i in data[offset + row * width:offset + (row + 1) * width]] for row in range(height)]


class ShippedPictureTest(unittest.TestCase):
    """The picture listed in the map's binaries.json."""

    @classmethod
    def setUpClass(cls):
        listed = json.loads((ROOT / 'projects' / '799x' / 'binaries.json').read_text(encoding='utf-8'))[ENTRY]
        blob = blobs.Blob(listed['sha256'], listed['size'])
        blobs.fetch([blob])
        cls.picture = read_blp(blob.path.read_bytes())

    def brightness(self, x: float, y: float) -> float:
        column, row = pixel_of(OBSERVER_MINIMAP, x, y)
        return sum(self.picture[row][column]) / 3

    def test_it_shows_the_terrain_at_its_place(self):
        for name, place in GROUND.items():
            self.assertGreater(self.brightness(*place), BLACK_MAX, name)
        for name, place in BLACK.items():
            self.assertLessEqual(self.brightness(*place), BLACK_MAX, name)

    def test_the_map_shows_this_picture_to_observers(self):
        addon = (ADDONS / '47-observerminimap.j').read_text(encoding='utf-8')
        self.assertIn(ENTRY.replace('/', '\\\\'), addon)


class AreaTest(unittest.TestCase):
    def test_the_picture_covers_an_observers_minimap(self):
        self.assertEqual(OBSERVER_MINIMAP, Area(-3840, -4096, 3840, 3584))


@unittest.skipUnless(importlib.util.find_spec('PIL'), 'needs Pillow')
class DrawTest(unittest.TestCase):
    """The tool that draws the picture."""

    def test_a_spot_of_the_maps_picture_keeps_its_place_on_the_map(self):
        from PIL import Image
        source = Image.new('RGB', (SIZE, SIZE), (40, 60, 20))
        spot = (1500, -2000)
        column, row = pixel_of(PLAYABLE, *spot)
        source.paste((255, 255, 255), (column - 3, row - 3, column + 4, row + 4))
        picture = read_blp(to_blp(draw(source)))
        column, row = pixel_of(OBSERVER_MINIMAP, *spot)
        self.assertGreater(sum(picture[row][column]) / 3, 200)
        bright = sum(sum(colour) > 450 for line in picture for colour in line)
        self.assertTrue(20 <= bright <= 49, f'one spot, a little smaller than its 7 x 7 pixels: {bright} pixels')
        self.assertLess(sum(picture[2][2]) / 3, 5, 'black around the map')


if __name__ == '__main__':
    unittest.main()
