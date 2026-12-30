#!/usr/bin/env python3
"""Draws the plain colours of the end screen's panels (projects/799x/addons/49a-frames.j) as small textures.

The game paints a panel only with a texture, so every colour is one small picture:

    python3 tools/endscreen/make_skin.py <folder>
    ./ff blobs add 799x war3mapImported/<file> <folder>/<file>     (for every file)
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from observer_minimap import to_blp  # noqa: E402

COLOURS = {
    'ffink': (7, 9, 9),          # the background
    'ffpanel': (19, 24, 23),     # a panel
    'ffraised': (27, 34, 33),    # a row on a panel
    'ffbutton': (38, 48, 46),    # a button
    'fftrack': (43, 51, 49),     # the empty part of a bar
    'ffmine': (27, 69, 50),      # the watching player's team
    'ffmine2': (40, 102, 74),    # the watching player
    'ffgreen': (95, 208, 138),   # the filled part of a bar
    'ffbest': (233, 236, 230),   # the best of all players
}


def main() -> None:
    """Writes one texture per colour into the folder given on the command line."""
    from PIL import Image
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for name, colour in COLOURS.items():
        (folder / f'{name}.blp').write_bytes(to_blp(Image.new('RGB', (8, 8), colour)))


if __name__ == '__main__':
    main()
