"""Draws the minimap picture observers of the 9v3 map (799X) get, from the map's own minimap picture.

Warcraft III spreads the minimap's terrain picture over the area the watcher's camera limits allow plus 512 on every
side, and places the building dots in that same area. The map's own picture (war3mapMap.blp) fits the players' limits.
An observer's camera reaches the whole playable area, so an observer needs a picture of that larger area: the same
terrain at its true place, and black around the playable area, which the map's own picture shows.

Usage (after a terrain change, with the new war3mapMap.blp taken out of the map; needs Pillow):
    python tools/observer_minimap.py <war3mapMap.blp> <ObserverMinimap.blp>
    ff blobs add 799x war3mapImported/ObserverMinimap.blp <ObserverMinimap.blp>
"""
from __future__ import annotations

import argparse
import struct
from dataclasses import dataclass
from pathlib import Path

SIZE = 256
MARGIN = 512


@dataclass(frozen=True)
class Area:
    """A rectangle of the map, in game coordinates (y grows to the north)."""
    left: float
    bottom: float
    right: float
    top: float

    def grown(self, by: float) -> 'Area':
        """The area with `by` added on every side."""
        return Area(self.left - by, self.bottom - by, self.right + by, self.top + by)


PLAYABLE = Area(-3328, -3584, 3328, 3072)
OBSERVER_MINIMAP = PLAYABLE.grown(MARGIN)


def draw(source, target: Area = OBSERVER_MINIMAP):
    """Draws the terrain picture of `target`.

    Args:
        source: The map's own minimap picture (a Pillow image, SIZE x SIZE).
        target: The part of the map to show.

    Returns:
        A new RGB image, SIZE x SIZE, black around the terrain of the map's own picture.
    """
    from PIL import Image
    width, height = PLAYABLE.right - PLAYABLE.left, PLAYABLE.top - PLAYABLE.bottom
    across = ((target.right - target.left) / width, 0, (target.left - PLAYABLE.left) / width * SIZE)
    down = (0, (target.top - target.bottom) / height, (PLAYABLE.top - target.top) / height * SIZE)
    return source.convert('RGB').transform((SIZE, SIZE), Image.Transform.AFFINE, across + down,
                                           Image.Resampling.BICUBIC)


def to_blp(picture) -> bytes:
    """Encodes an RGB or RGBA image as a BLP1 texture (256 colours, with all smaller sizes the game may use)."""
    alpha = picture.getchannel('A') if picture.mode == 'RGBA' else None
    picture = picture.convert('RGB')
    colours = picture.quantize(256)
    palette = (colours.getpalette() + [0] * 768)[:768]
    levels, size = [], picture.size
    while True:
        level = colours if size == picture.size else picture.resize(size).quantize(palette=colours)
        opacity = alpha.resize(size).tobytes() if alpha else b''
        levels.append(level.tobytes() + opacity)
        if size == (1, 1):
            break
        size = (max(1, size[0] // 2), max(1, size[1] // 2))
    start = 28 + 2 * 16 * 4 + 256 * 4
    offsets, sizes = [], []
    for data in levels:
        offsets.append(start + sum(sizes))
        sizes.append(len(data))
    padding = [0] * (16 - len(levels))
    header = struct.pack('<4s6I', b'BLP1', 1, 8 if alpha else 0, picture.width, picture.height, 4 if alpha else 5, 1)
    entries = b''.join(struct.pack('4B', palette[3 * i + 2], palette[3 * i + 1], palette[3 * i], 0) for i in range(256))
    return header + struct.pack('<32I', *offsets, *padding, *sizes, *padding) + entries + b''.join(levels)


def main(argv: list[str] | None = None) -> None:
    """Draws the picture given on the command line."""
    from PIL import Image
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('source', type=Path)
    parser.add_argument('target', type=Path)
    args = parser.parse_args(argv)
    with Image.open(args.source) as source:
        args.target.write_bytes(to_blp(draw(source)))
    print(f'{args.target}: {args.target.stat().st_size} bytes')


if __name__ == '__main__':
    main()
