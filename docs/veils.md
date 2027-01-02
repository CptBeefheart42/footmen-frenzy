# Veils (799X)

Veils are a kind of skin: something any hero can wear over its head, only for show. They change nothing in the game's
rules. The code is `projects/799x/addons/52e-skins-veils.j`, the models come from `tools/veil/make_veil.py`.

| Style | Name | What it is |
|---|---|---|
| 0 | | nothing |
| 1 | Halo | a golden ring of light |
| 2 | Holy Veil | the ring, with a curtain of light falling from it around the head |
| 3 | Laurel Wreath | a green, leafy wreath like a Roman emperor's |

Who wears which style is decided by the skin shop ([skins](skins.md)). The veils only ask it: four times a second every hero
whose choice, shape or owner has changed is dressed anew.

## What wears it

- Every hero of the player, and every shape a hero's skill turns it into (Metamorphosis, Robo-Goblin, Chemical Rage and
  so on), as soon as it takes that shape.
- The player's illusions, in the moment they appear. An illusion without the veil would show which hero is the real one.

## Where a hero wears it

The game offers two points over a hero. The "overhead" point floats over the middle of the body: right for a rider, wrong
for a wolf or a hunched hero, whose head is further in front. The "head" point moves with the head, but on most riders it is
the mount's head. So `FF_VL_Places` lists for every hero the point, how high the ring floats over it, and the ring's size.

A hero whose own model also holds its other shape (the demon, the Robo-Goblin) has a second head point for it, "head
alternate"; the normal one is switched off while the shape lasts.

The head point also leans with the head. The models stay level whatever they hang on, so a veil floats upright over a
hunched hero too.

The map can change the size of an effect on a unit, but not move it. That is why each style has one model file per height,
from `ffhaloring0.mdx` (lowest) up in steps of 10, and the map takes the nearest one. All styles use the same places.

## Adding a style

1. Draw it in `tools/veil/make_veil.py` as a function that returns its meshes around the middle of the ring, and add it to
   `STYLES`. The script then writes its files for every height.
2. List the files in `projects/799x/binaries.json` with `./ff blobs add`.
3. Add a line with the first part of the files' names to the end of `FF_VL_Styles` in the addon. It fits every hero without further work.
4. Put it into the shop: [skins](skins.md), "Adding a skin".

## Adding a hero or moving a veil

1. Start the stage: `./ff e2e run 799x veils`. It shows a hero on a free platform; type `!h 12` for hero 12 of the roster.
2. Type `!t 20 90 0 0` to try a place: 20 high, size 90 %, at the head (the third number 1 means overhead, the fourth 1 means in
   front of the point).
3. Write the place into `FF_VL_Places`. `tests/test_veils.py` fails while a hero of the roster has none.
