#!/usr/bin/env python3
"""Draws the small pictures the end screen is made of (projects/799x/addons/49a-frames.j, 49d-endpages.j).

The game paints a panel only with a texture, so every colour is one small picture. It also knows only upright rectangles:
a sloping edge is a half-filled picture (`ffup..`, `ffdn..`) that the page stretches to the slope it needs.

    python3 tools/endscreen/make_skin.py <folder>
    ./ff blobs add 799x war3mapImported/<file> <folder>/<file>     (for every file)
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from observer_minimap import to_blp  # noqa: E402

INK = (7, 9, 9)
COLOURS = {
    'ffink': INK,                # the background
    'ffpanel': (19, 24, 23),     # a panel
    'ffraised': (27, 34, 33),    # a row on a panel
    'ffbutton': (38, 48, 46),    # a button
    'fftrack': (43, 51, 49),     # the empty part of a bar
    'ffmine': (27, 69, 50),      # the watching player's team
    'ffmine2': (40, 102, 74),    # the watching player
    'ffgreen': (95, 208, 138),   # the filled part of a bar
    'ffbest': (233, 236, 230),   # the best of all players
    'fftier': (35, 134, 54),     # the badge of a base tier
    'fflevel': (158, 106, 3),    # the badge of a hero level
}
# The game's player colours, TeamColor00 to TeamColor11.
PLAYERS = ((255, 3, 3), (0, 66, 255), (28, 230, 185), (84, 0, 129), (255, 252, 0), (254, 138, 14), (32, 192, 0),
           (229, 91, 176), (149, 150, 151), (126, 191, 241), (16, 98, 70), (78, 42, 4))
# Gold, silver and bronze.
METALS = ((238, 184, 48), (188, 198, 208), (192, 116, 58))
SIZE = 64
FINE = 8


def shape(colour: tuple[int, int, int], draw_on) -> Image.Image:
    """A picture in one colour whose opacity `draw_on(drawing, side)` paints, `side` pixels wide, with smooth edges."""
    mask = Image.new('L', (SIZE * FINE, SIZE * FINE), 0)
    draw_on(ImageDraw.Draw(mask), SIZE * FINE)
    picture = Image.new('RGBA', (SIZE, SIZE), colour + (0,))
    picture.putalpha(mask.resize((SIZE, SIZE), Image.Resampling.BOX))
    return picture


def slope(colour: tuple[int, int, int], falling: bool) -> Image.Image:
    """The part above a line from corner to corner; `falling` lines go down to the right."""
    def paint(drawing: ImageDraw.ImageDraw, side: int) -> None:
        corners = [(0, 0), (side, 0), (side, side)] if falling else [(0, 0), (side, 0), (0, side)]
        drawing.polygon(corners, fill=255)
    return shape(colour, paint)


def arrow(right: bool) -> Image.Image:
    """An arrow head for the buttons that turn the pages."""
    def paint(drawing: ImageDraw.ImageDraw, side: int) -> None:
        tip, back = (0.64, 0.38) if right else (0.36, 0.62)
        points = [(back * side, 0.22 * side), (tip * side, 0.5 * side), (back * side, 0.78 * side)]
        drawing.line(points, fill=255, width=side // 11, joint='curve')
        for x, y in points:
            drawing.ellipse((x - side / 22, y - side / 22, x + side / 22, y + side / 22), fill=255)
    return shape((233, 236, 230), paint)


def skull() -> Image.Image:
    """The red skull over the picture of a base that fell."""
    side = SIZE * FINE
    unit = side / 20
    large = Image.new('RGBA', (side, side), (13, 17, 23, 0))
    drawing = ImageDraw.Draw(large)
    for grow, colour in ((0.7, (13, 17, 23, 255)), (0.0, (248, 81, 73, 255))):
        drawing.ellipse([unit * v for v in (4 - grow, 3 - grow, 16 + grow, 14 + grow)], fill=colour)
        drawing.rounded_rectangle([unit * v for v in (6.2 - grow, 11 - grow, 13.8 + grow, 16.4 + grow)], unit, fill=colour)
    for left in (6.0, 11.0):
        drawing.ellipse([unit * v for v in (left, 7.6, left + 3.0, 11.0)], fill=(13, 17, 23, 255))
    return large.resize((SIZE, SIZE), Image.Resampling.BOX)


def door() -> Image.Image:
    """The open door of a player who left."""
    side = SIZE * FINE
    unit = side / 20
    large = Image.new('RGB', (side, side), (33, 38, 45))
    drawing = ImageDraw.Draw(large)
    drawing.rectangle([unit * v for v in (4.5, 3.5, 11.5, 16.5)], fill=(72, 80, 90), outline=(170, 178, 188), width=int(unit * 1.2))
    drawing.line([unit * v for v in (9.5, 10, 17, 10)], fill=(233, 236, 230), width=int(unit * 1.7))
    drawing.line([unit * v for v in (14.2, 7, 17.2, 10, 14.2, 13)], fill=(233, 236, 230), width=int(unit * 1.7), joint='curve')
    return large.resize((SIZE, SIZE), Image.Resampling.BOX)


def medal(metal: tuple[int, int, int]) -> Image.Image:
    """A medal on its ribbon, for the first three places."""
    side = SIZE * FINE
    unit = side / 20
    large = Image.new('RGBA', (side, side), INK + (0,))
    drawing = ImageDraw.Draw(large)
    for left, right, colour in ((3.6, 9.4, (52, 92, 170, 255)), (10.6, 16.4, (38, 70, 136, 255))):
        lean = 3.2 if left < 10 else -3.2
        drawing.polygon([(unit * x, unit * y) for x, y in ((left, 0.5), (right, 0.5), (right + lean, 10), (left + lean, 10))], fill=colour)
    dark, light = tuple(int(v * .62) for v in metal), tuple(min(255, int(v * 1.22)) for v in metal)
    for radius, colour in ((7.2, INK), (6.6, dark), (6.0, metal), (4.5, dark), (4.1, light)):
        drawing.ellipse([unit * v for v in (10 - radius, 12.6 - radius, 10 + radius, 12.6 + radius)], fill=colour + (255,))
    return large.resize((SIZE, SIZE), Image.Resampling.BOX)


def pictures() -> dict[str, Image.Image]:
    """Every picture by its name."""
    found = {name: Image.new('RGB', (8, 8), colour) for name, colour in COLOURS.items()}
    for name, colour in [('ink', INK)] + [(f'{i:02}', colour) for i, colour in enumerate(PLAYERS)]:
        found['ffup' + name] = slope(colour, falling=False)
        found['ffdn' + name] = slope(colour, falling=True)
    found['ffshade'] = Image.new('RGBA', (8, 8), INK + (150,))
    found.update(ffleft=arrow(right=False), ffright=arrow(right=True), ffskull=skull(), ffdoor=door())
    found.update({f'ffmedal{place}': medal(metal) for place, metal in enumerate(METALS, 1)})
    return found


def main() -> None:
    """Writes one texture per picture into the folder given on the command line."""
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for name, picture in pictures().items():
        (folder / f'{name}.blp').write_bytes(to_blp(picture))


if __name__ == '__main__':
    main()
