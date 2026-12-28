---
name: build-test-map
description: Build a map from the current branch and put it into the person's Warcraft III Tests folder so they can play it. Use when someone wants to try a change in the game.
---

# Build and install a test map

1. `ff check` first if anything changed since the last one (a test map from a failing build wastes a game).
2. By default, `ff install <map>` names playtest / untagged builds `TEST_Footmen_Frenzy_<x.y.z>_<short_git_hash>.w3x`
   (or `TEST_Footmen_Frenzy_Solo_<own_version>_<short_git_hash>.w3x` for Solo). Pass `--name "<name>"` only if a custom
   name is requested.
3. `ff install <map>` (or `ff install <map> --name "<name>"`). On Windows the map goes to
   `Documents/Warcraft III/Maps/Tests/<family>`; on Linux to the `maps_folder` in `ff.local.json` (ask the person for
   their Warcraft III Maps folder if it is missing).
4. Tell the person, in plain words: start Warcraft III, Custom Game, open the `Tests` folder, then `<family>`, pick the
   map (the one active test map; earlier ones are in `Test Archives`). Say what to look at to check the change, and what
   a single player test can't show (multiplayer, the bot's scoring).
