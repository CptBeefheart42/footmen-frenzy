# The player's settings: files, names, rules

The Settings window (F9) and the Skins window (F8) of 799X keep a player's choices in files on their own computer, in Warcraft III's
`CustomMapData` folder. Updating the map leaves that folder alone, so the choices stay from release to release, as long
as every release keeps the rules below.

| file | holds | read and written by |
|---|---|---|
| `ff-settings.txt` | every option of the table below except the ten hero keys | 799X |
| `ff-skins.txt` | the skins of heroes that have their own ([skins](skins.md)) | 799X |
| `ff-config.txt` | the zoom and the ten hero keys | 799X |
| `FFR_Zoom.txt`, `FF799X_Hotkeys.pld` | the same two halves as maps before 7.10.0 wrote them | read while there is no `ff-config.txt`; never written |

The game reads a file once: every later reading in the same game gives the first text again, whatever has been saved
since. So the map keeps what it read and saved, and a file changed by hand counts from the next start of the game.

A file's name needs an ending. Warcraft III 3.0 neither writes nor reads a file without one, and says nothing; the
simulation does the same.

## `ff-settings.txt`

```
FFS1;pool.keep=150;vote.heroes=ap;key.clear=Alt-Q
```

`FFS1` is the layout. Then one `<name>=<value>` for each option that differs from its standard value, in any order.

| name | standard | values | what it does | who knows it |
|---|---|---|---|---|
| `camera.observer` | `manual` | `manual\|auto` | `auto`: an observer starts with the automatic camera (`-cam`) | every game |
| `pool.keep` | `0` | `0\|50\|150\|250\|500` | the gold F3 and `-pool` leave the player; also set by the reserve in the pool menu | every game |
| `pool.menu` | `off` | `off\|on` | the pool menu opens by itself once pooling is open | every game |
| `vote.pool` | `ask` | `ask\|allow\|none` | the vote on pooling in Public games | every game |
| `vote.heroes` | `ask` | `ask\|sd\|ap\|ar` | the vote on heroes in Public games: Single Draft, All Pick, All Random | every game |
| `endscreen.show` | `scene` | `scene\|off` | `scene`: the end screen stays until the player ends the game; `off`: the game ends by itself ten seconds after the end screen opened | every game |
| `skin.veil` | `0` | `0..99` | the veil of all heroes without their own skins; 0 is none ([skins](skins.md)) | every game |
| `skin.others` | `on` | `off\|on` | shows the other players' skins | every game |
| `key.clear` | `F2` | a key | clears the messages | this computer |
| `key.pool` | `F3` | a key | sends gold to a teammate | every game |
| `key.summons` | `F4` | a key | selects the player's summoned units | every game |
| `hero.skill1` ... `hero.skill4` | `none` | a key | uses the hero's skill; in `ff-config.txt` | this computer |
| `hero.item1` ... `hero.item6` | `none` | a key | uses the item in that place; in `ff-config.txt` | this computer |

While `project.json` has the page `"hotkeys"` switched off (`"menu"`, `"pages"`), the options that take a key are values
this map does not know (rule 2): F2 and F3 keep their standard jobs, no other key does anything, and what a file holds for
them stays in it. Debug mode (`-debug`) switches the page on for the running game.

A key is `A` to `Z` or `Num0` to `Num9`, each also with `Alt-` in front, or `F2`, `F3`, `F4`, or `none`.

"Every game" means the choice is sent to the computers of all players, because it changes the game for everybody.
"This computer" means it never leaves the player's computer.

## `ff-skins.txt`

```
FFK1;H005=2;E00F=0
```

`FFK1` is the layout. Then one row for each hero with its own skins: the unit code of the hero, `=`, and the number of its
skin of each kind, in the order of `FF_SK_Kinds`, with `|` between them. `0` is none, and a kind without a number is none
too. A hero without a row wears the choice for all heroes. Only `skin.` options have a place here.

The rules below count for this file as well. A hero or a kind of skin the map does not know goes back into the file; when the
file would get too long, the rows of unknown heroes are dropped first. Every game is told these rows, and checks for each
skin whether the player may wear it.

## `ff-config.txt`

```
2600|K1081087069000000000000000101337
```

The zoom, `|`, then `K1` and ten numbers of three digits: skill 1-4, item 1-6. A number is Warcraft III's number of the
key, plus 256 with Alt; `000` is none. One half may be empty. Whoever saves one half keeps the other.

## Rules every release keeps

1. **A name stays for good.** An option is never renamed, never gets another meaning, and the name of a removed one is
   never used again. A value keeps its meaning too; new values may be added.
2. **What a map does not know, it keeps.** Names of other releases go back into the file when the map saves, and so does
   a value it does not know, until the player changes that option.
3. **What is not allowed does not count.** A wrong value is the standard value, for that option only. Every game also
   checks the values other players send.
4. **The layouts `FFS1` and `FFK1` stay.** A layout old maps could not read gets a new file name, and the map reads the old
   file as long as there is no new one.
5. **The file has room for 2,000 characters.** All options together, each with its longest value, stay below 1,500.
6. **A file is written only after the player changed something**, about a second later. A file that could not be read when
   the game started is read once more before that.
7. **Nothing is unlocked by these files.** Players can write anything into them; who may wear a skin is checked by every
   game.

To add an option: one line in `FF_SO_Init` (`projects/799x/addons/51b-settings-options.j`), one row above, its control on
a page, a step in the e2e scenario `settings` with its value in `tests/e2e/check_settings.py`, and a new folder in
`tests/data/player-files/` with a file that holds it.
The checks fail when one of them is missing. The folders there are the files of each release; they are never changed.

## Counting which settings are used

To see which settings are worth keeping, a bot that watches a game writes `ff_menu_<token>.txt`:

```
format,1
people,<players>,<observers>
option,<name>,<value>,<n>      n people play with this value, which is not the standard one
did,<name>,<n>                 n people did this at least once in the game
```

`did` names are `page.<page>` (opened it: `game`, `end_screen`, `hotkeys`, `commands`, `whats_new`, `credits`, and `skins`,
`skins_heroes`, `skins_help` of the Skins window), `key.<option>` (has an own key; never which one), `zoom` (has an own zoom)
and `use.skill`, `use.item`, `use.pool`, `use.summons`, `use.clear`, `use.reset`.

The file holds only how many: no name, no slot, no key. Bots are not counted, and no other computer writes it. The
hosting bot hands it to the league, which adds it to one total per day (efl-bot, `GET /menu_use` and the analytics
report). `"usage": false` under `"menu"` in
`project.json` switches the counting off.
