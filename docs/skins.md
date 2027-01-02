# The skin shop (799X)

Skins are only for looks: they change nothing in the game's rules. The Skins window (the button "Skins" in the top bar,
or F8) shows everybody the skins they can wear or earn. One they may not wear yet is dim and says who it is for. One nobody
can earn shows only to those who own it.

The code is in `projects/799x/addons/`:

| File | What it does |
|---|---|
| `52a-skins-list.j` | the kinds of skins, the skins, and the groups of people they are for. No other file knows a skin or a group by name |
| `07-skin-owners.j` | who is in which group; the build writes it (`tools/ff/skin_owners.py`) |
| `52b-skins-heroes.j` | the heroes, from the map's roster, and the shapes that count as the same hero |
| `52c-skins-choice.j` | decides what each hero wears: the choice for all heroes or the hero's own, whether the player may wear it, trying on, hiding the others' skins |
| `52d-skins-store.j` | the heroes' own skins in a file on the player's computer, and on their way to every game |
| `52e-skins-veils.j` | draws the veils ([veils](veils.md)); a file like this for each kind of skin |
| `52f-skins-rows.j` | the window: a row of skins for each kind |
| `52g-skins-heroes-table.j` | the window: the table of all heroes |
| `52h-skins-help.j` | the window: the page "How it works" |
| `52i-skins-window.j` | the window itself and its pages |
| `52z-skins.j` | the start |

`"skins": false` under `"menu"` in `project.json` switches the shop off; it is also off without the settings menu, whose
window and files it uses.

## What players can do

- **General:** a click on a skin puts it on all their heroes. All players see it, and it is saved for the next games.
- **Custom heroes:** a table of all heroes. A click on a hero, then on a skin, gives this hero its own skins, and the
  choice under "General" does not count for it any more, for no kind of skin. Heroes with their own skins have a tick.
  "Reset this hero" gives it the general ones back. "My hero" opens the hero they play.
- **A dim skin** is locked. A click on it says who it is for, and "Try it on" shows it on the player's own heroes for 30
  seconds. Only they see it. It needs a hero in the game.
- **Show other players' skins** hides those of everybody else on their screen; their own stays.
- **Debug mode** (`-debug`) opens every skin of the shop to everybody in that game. What they wear then is not saved.

The table takes new heroes from the roster by itself. When there are more than 98, it gets a scroll bar, and the mouse wheel
turns it too.

The winners on the hill of the end screen wear the veils they have in the game. Heroes that change hands with `-swap` wear
what their new owner chose.

## Adding a skin

1. Make a square picture, 128 x 128, and list it with `./ff blobs add 799x war3mapImported/<name>.blp <file>`.
2. Add one line to `FF_SK_Skins` in `52a-skins-list.j`: its kind, its number, its name (up to 16 letters), the picture and
   the group of people it is for. 0 means everybody.

A skin that is not ready for players has `FF_SK_LATER` in place of the group: it is not in the window, and nobody can wear it.
A row with more than five skins turns with arrows.

The number is what players' files keep, 1 to 99. It never changes, and the number of a removed skin stays unused.

## Giving somebody a skin

Skins belong to groups of people ("Map team", "Season winner", "Champion rank 3"); the shop shows the group's name under a locked skin.

Who is in a group is in the league's database, and a **release** takes it from there: the workflow reads
https://footmen-frenzy.com/skin_owners and the build writes the list into the map. So somebody's skins come with the next
release of the map.

- **Map team:** the list "Skins: Map team" on the admin page's Rosters tab. Somebody with several accounts has an entry for
  each. Nobody can get into this group by playing (`FF_SK_closed`), so the shop shows its skins to nobody else.
- **Season winner:** number 1 of every paid-out season, on both ladders, without any work. The list "Skins: Season winner" is for
  more accounts.
- **Champion rank 3:** everyone who has reached Champion rank 3 on either ladder, without any work. The list "Skins: Champion
  rank 3" is for more accounts.

There is no release when the list can't be read, a group has nobody in it, or an entry is no battletag: otherwise people would
lose their skins with an update.

**Test maps** (`ff build`, `ff install`) and the tests use `projects/799x/skin-owners.json`, a list of the same form.

## Adding a group

1. Add its key to the league (`skins.py` in `efl-bot`), deploy the website, and fill its list.
2. Add one line to `FF_SK_Groups` in `52a-skins-list.j`, with the same key and the name for the shop, and the group to
   `skin-owners.json`.

## Adding a kind of skin

1. Write a file that draws it, as `52e-skins-veils.j` does for veils, and start it in `52z-skins.j`. It asks two things about
   a unit: `FF_SK_LookOf(unit, kind)` is a number that changes whenever the unit has to be dressed anew, the same on every
   computer; `FF_SK_Seen(unit, kind)` is the skin to draw on this computer. Everything that makes or removes objects follows
   the first one; only the picture may follow the second.
2. Add an option that keeps the choice for all heroes, `skin.<kind>` ([settings format](settings-format.md)).
3. Add the kind to the end of `FF_SK_Kinds` in `52a-skins-list.j`. Its row appears by itself under "General" and for every
   hero, and a hero's own choice is saved without more work. The page has room for four rows.
