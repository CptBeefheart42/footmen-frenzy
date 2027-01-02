"""Draws the veils heroes can wear over their heads: a ring of light, the ring with a curtain of light, a laurel wreath.

Usage: make_veil.py <folder>

An effect on a unit can be sized by the map but not moved, so there is one file per height of the ring over the point it
is attached to, and the map picks the file (projects/799x/addons/52e-skins-veils.j). The files are listed in a project's
binaries.json with `ff blobs add 799x war3mapImported/<file> <folder>/<file>`.
"""
import math
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from observer_minimap import to_blp  # noqa: E402
from veil.mdx import (ADDITIVE, BLEND, TWO_SIDED, UNFOGGED, UNSHADED, UPRIGHT, Animation, Bone, Mesh, Track,  # noqa: E402
                      model)

FOLDER = 'war3mapImported\\'
GOLD, GLOW = FOLDER + 'ffveilgold.blp', FOLDER + 'ffveilglow.blp'
LIGHT, LEAF = FOLDER + 'ffveillight.blp', FOLDER + 'ffveilleaf.blp'
# The ring at size 1: how wide it is, and how thick.
WIDE, THICK = 17.0, 1.7
# The curtain: how far it falls, and how much wider it is at its hem.
FALL, FLARE = 30.0, 1.3
# The laurel: how wide it is, how far under the ring's place it sits, how much its front is lifted, and its sprigs a side.
LAUREL_WIDE, LAUREL_UNDER, LAUREL_TILT, SPRIGS = 15.0, 7.0, math.radians(10), 10
# The heights at size 1: the file with number n has the ring at LOW + STEP * n. The files from FRONT_FROM on are for heroes
# with their head in front of the point: number FRONT_FROM + n is as high as number n, and FORWARD in front.
LOW, STEP, HEIGHTS = -30, 10, 13
FRONT_FROM, FORWARD, FRONT_HEIGHTS = 100, 50.0, (1, 2)
NUMBERS = [*range(HEIGHTS), *(FRONT_FROM + n for n in FRONT_HEIGHTS)]
# A veil that is taken off shrinks away.
STAND, DEATH = Animation('Stand', 1000, 5000), Animation('Death', 6000, 6300, once=True)
# The model's own clocks, which run whatever animation plays: bobbing and breathing, and the curtains' turns.
LOOPS = [4000, 14000, 9000]
SOLID = (BLEND, UNSHADED | UNFOGGED)
SHEET = (BLEND, UNSHADED | TWO_SIDED | UNFOGGED)
SHINE = (ADDITIVE, UNSHADED | TWO_SIDED | UNFOGGED)


def breathing(low: float, high: float) -> Track:
    """How strong a light is: it swells from `low` to `high` and back."""
    return Track('KGAO', [(0, (low,)), (LOOPS[0] // 2, (high,)), (LOOPS[0], (low,))], 0)


def turning(loop: int, way: int) -> Track:
    """A full turn around the upright axis on the model's clock `loop`; `way` is 1 or -1."""
    steps = 8
    return Track('KGRT', [(LOOPS[loop] * k // steps, (0, 0, math.sin(way * math.pi * k / steps), math.cos(math.pi * k / steps)))
                          for k in range(steps + 1)], loop)


def place(number: int) -> tuple[float, float, float]:
    """Where the ring of the file with this number is, seen from the point it is attached to: forward, left, up."""
    front, height = divmod(number, FRONT_FROM)
    return front * FORWARD, 0.0, LOW + STEP * height


def bones(number: int) -> list[Bone]:
    """The joints: the point, the ring that bobs in its place over it, and two curtains that turn against each other.

    A hero's head leans and nods; the light stays level over it. A ring in front of the point has to turn with the hero
    instead, and its point (overhead) never leans.
    """
    spot = place(number)
    shrink = Track('KGSC', [(STAND.start, (1, 1, 1)), (STAND.end, (1, 1, 1)), (DEATH.start, (1, 1, 1)), (DEATH.end, (.01, .01, .01))])
    bob = Track('KGTR', [(0, (0, 0, 0)), (LOOPS[0] // 2, (0, 0, 1.6)), (LOOPS[0], (0, 0, 0))], 0)
    return [Bone('Point', kind=0 if number >= FRONT_FROM else UPRIGHT), Bone('Ring', 0, spot, [bob, shrink]),
            Bone('Curtain', 1, spot, [turning(1, 1)]), Bone('Curtain Behind', 1, spot, [turning(2, -1)])]


def moved(meshes: list[Mesh], spot: tuple[float, float, float]) -> list[Mesh]:
    """The meshes, drawn around the middle, moved to `spot`."""
    for mesh in meshes:
        mesh.points = [tuple(p + s for p, s in zip(point, spot)) for point in mesh.points]
    return meshes


def ring() -> list[Mesh]:
    """The golden ring and the glow around it: a flat one seen from above, an upright one seen from the side."""
    gold = Mesh(GOLD, SOLID, 1)
    flat, upright = Mesh(GLOW, SHINE, 1, fade=breathing(.7, 1)), Mesh(GLOW, SHINE, 1, fade=breathing(.45, .65))
    parts, sides = 32, 8

    def turn(column):
        a = 2 * math.pi * column / parts
        return math.cos(a), math.sin(a)

    def tube(row, column):
        (c, s), b = turn(column), -2 * math.pi * row / sides
        out, up = math.cos(b), math.sin(b)
        r = WIDE + THICK * out
        return (c * r, s * r, THICK * up), (c * out, s * out, up), (column / parts * 4, .5 - .5 * up)

    def disc(row, column):
        (c, s), r = turn(column), WIDE * (.42 + 1.16 * row)
        return (c * r, s * r, 0), (0, 0, 1), (column / parts, row)

    def band(row, column):
        c, s = turn(column)
        return (c * WIDE, s * WIDE, 8 - 16 * row), (c, s, 0), (column / parts, row)

    gold.grid(sides, parts, tube)
    flat.grid(1, parts, disc)
    upright.grid(1, parts, band)
    return [gold, flat, upright]


def curtain() -> list[Mesh]:
    """Two thin curtains of light that fall from the ring around the head."""
    meshes = []
    for bone, reach, strong in ((2, 1.0, .8), (3, .93, .55)):
        mesh, parts, rows = Mesh(LIGHT, SHINE, bone, fade=breathing(strong * .75, strong)), 24, 4

        def fold(row, column, reach=reach):
            a, down = 2 * math.pi * column / parts, row / rows
            r = WIDE * reach * (1 + (FLARE - 1) * down ** 1.6)
            return (math.cos(a) * r, math.sin(a) * r, -FALL * down), (math.cos(a), math.sin(a), 0), (2 * column / parts, down)

        mesh.grid(rows, parts, fold)
        meshes.append(mesh)
    return meshes


def laurel() -> list[Mesh]:
    """A green laurel wreath: two leafy branches that start at the back of the head and leave the forehead open."""
    wreath, open_front = Mesh(LEAF, SHEET, 1), math.radians(20)
    # a leaf from its root to its tip: how far along, and how wide there
    shape = ((0, .1), (.35, 1), (.7, .8), (1, 0))

    def worn(x, y, z):
        """A point of the flat wreath as it sits on the head: lower than the ring, its front lifted."""
        c, s = math.cos(LAUREL_TILT), math.sin(LAUREL_TILT)
        return x * c - z * s, y, x * s + z * c - LAUREL_UNDER

    def around(side, along):
        """The direction from the middle to a branch, which runs from the back (0) to the open front (1)."""
        a = side * (math.pi - along * (math.pi - open_front))
        return math.cos(a), math.sin(a)

    def leaf(side, along, out, up, size):
        """One leaf that points to the front and leans outwards and up."""
        c, s = around(side, along)
        ahead, lean = (side * s, -side * c, 0), (out * c, out * s, up)
        points = [.8 * p + .6 * q for p, q in zip(ahead, lean)]
        across = (points[1] * lean[2] - points[2] * lean[1], points[2] * lean[0] - points[0] * lean[2],
                  points[0] * lean[1] - points[1] * lean[0])

        def place(row, column):
            far, wide = shape[row]
            fold = .09 * wide if column == 1 else 0
            return (worn(*(r * LAUREL_WIDE + size * (far * p + .24 * wide * (column - 1) * w - fold * q)
                           for r, p, w, q in zip((c, s, 0), points, across, lean))), (0, 0, 1), (.08 + .42 * column, 1 - .9 * far))

        wreath.grid(len(shape) - 1, 2, place)

    for side in (1, -1):
        for sprig in range(SPRIGS):
            size = 9.6 - 1.8 * sprig / SPRIGS + .7 * math.sin(2.4 * sprig + side)
            for out, up in ((.95, .3), (-.3, .95), (.5, -.87)):
                leaf(side, sprig / SPRIGS, out, up, size)

        def stem(row, column, side=side):
            (c, s), b = around(side, column / 12), -2 * math.pi * row / 3 * side
            r = LAUREL_WIDE + .6 * math.cos(b)
            return worn(c * r, s * r, .6 * math.sin(b)), (0, 0, 1), (.98, .98)

        wreath.grid(3, 12, stem)
    return [wreath]


def leaf_picture(size: int = 32) -> Image.Image:
    """Draws a laurel leaf: a pale vein in the middle, one half in the light and one in the shade, lighter at the tip."""
    picture = Image.new('RGB', (size, size))
    light, shade, vein = (126, 190, 58), (62, 128, 38), (206, 232, 140)
    for x in range(size):
        across = (x + .5) / size
        side, middle = light if across < .5 else shade, max(0.0, 1 - abs(across - .5) * 12)
        for y in range(size):
            k = 1.22 - .5 * y / (size - 1)
            picture.putpixel((x, y), tuple(min(255, int(k * (a + (b - a) * middle))) for a, b in zip(side, vein)))
    return picture


def gold_picture(size: int = 32) -> Image.Image:
    """Draws the ring's gold: nearly white on top, deep gold below."""
    picture = Image.new('RGB', (size, size))
    for y in range(size):
        t = y / (size - 1)
        for x in range(size):
            k = 1 + .05 * math.cos(2 * math.pi * x / size)
            picture.putpixel((x, y), tuple(min(255, int(k * (a + (b - a) * t ** .8))) for a, b in ((255, 236), (246, 158), (196, 36))))
    return picture


def glow_picture(size: int = 64) -> Image.Image:
    """Draws the glow across the ring: strongest in the middle, gone at both edges."""
    picture = Image.new('RGB', (size // 4, size))
    for y in range(size):
        k = math.sin(math.pi * (y + .5) / size) ** 3
        for x in range(size // 4):
            picture.putpixel((x, y), (int(235 * k), int(165 * k), int(58 * k)))
    return picture


def light_picture(size: int = 128) -> Image.Image:
    """Draws the curtain: soft folds of light, bright under the ring and gone at the hem. It repeats without a seam."""
    picture = Image.new('RGB', (size, size))
    for x in range(size):
        a = 2 * math.pi * x / size
        folds = .5 + .26 * math.sin(3 * a) + .16 * math.sin(7 * a + 1.3) + .12 * math.sin(13 * a + .4)
        for y in range(size):
            down = y / (size - 1)
            k = max(0.0, folds) * (1 - down) ** 1.35 * min(1.0, 12 * down + .35)
            picture.putpixel((x, y), (int(228 * k), int(198 * k), int(128 * k)))
    return picture


# The styles by the first part of their file names: what is drawn of each, in drawing order.
STYLES = {'ffhaloring': ring, 'ffholyveil': lambda: curtain() + ring(), 'fflaurel': laurel}


def built(style: str, number: int) -> bytes:
    """The contents of a style's file with this number."""
    return model(f'{style}{number}', moved(STYLES[style](), place(number)), bones(number), [STAND, DEATH], LOOPS)


def files() -> dict[str, bytes]:
    """Every model and picture by file name."""
    models = {f'{style}{number}.mdx': built(style, number) for style in STYLES for number in NUMBERS}
    return models | {'ffveilgold.blp': to_blp(gold_picture()), 'ffveilglow.blp': to_blp(glow_picture()),
                     'ffveillight.blp': to_blp(light_picture()), 'ffveilleaf.blp': to_blp(leaf_picture())}


def main() -> None:
    """Writes the files into the folder given on the command line."""
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for name, data in files().items():
        (folder / name).write_bytes(data)
        print(f'{name}: {len(data)} bytes')


if __name__ == '__main__':
    main()
