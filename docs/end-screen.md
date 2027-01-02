# The end screen (799X)

When a game is won, a show of five pages opens for everybody instead of the map's plain victory or defeat window:

| Page | What it shows |
|---|---|
| Winners | the winning heroes on a hill of gold, their army behind them (the troops of those who got further than footmen), the beaten heroes in front, a city court or a forest around (the setting `scene`). Who bought them stands there with their penguins, their Altar of the Gods and the Ring of J33bus as a halo; the key items are above the name plates |
| Match | every player's share of the gold value from start to end as flowing bands in the players' colours, like the website's timeline: base tiers and hero level 16 on the bands, fallen bases, leavers, key items and other events on the time line, all of them in a list below; the mouse over the picture shows how everybody stood |
| Teams | the four teams side by side, and the player's own numbers beside their rebuilt base, with a gold, silver or bronze medal for the first three of all players; an observer goes through all players with two arrows |
| Stats | everybody's numbers in one table, with how many medals of each kind they won; a click on a player shows what they were best at and what their hero carried last |
| Awards | up to six awards on cards of the same size, on each the hero of the player who won it |

Nothing turns by itself: every player turns their own pages with the strip at the top (tabs, two arrows, the mouse wheel
over them) or the left and right arrow keys and Tab, and stays until they click "End game", which works from six seconds
after the start on, because people still click units when the show opens. Nobody is sent out after a time limit, except who
chose "Leave after 10 seconds" in the settings (F9, page "End screen"): their game ends by itself, with their result, and the
others stay. Only the league's bots still get the map's own end window, because they leave by themselves.

`"on": false` under `"end_screen"` in `project.json` switches the show off: every game then ends with the map's own windows,
20 seconds after the win.

While the show is on, nothing in the game behind it can be selected or commanded, neither with the mouse nor with the hero
and group keys.

## Try it out

The commands work once debug mode is on (`-debug`, in the first minutes of the game, never in a game an EFL bot hosts):

- `-endscreen 3` shows the end screen with a made-up match that team 3 won, in the running game. Players who are in the
  game keep their name, hero and troops. "Back to the game" ends it for everybody.
- `-endscreen 3 forest` or `-endscreen 3 city` also chooses what surrounds the winners, for the rest of the game.
- `-endgame 1` makes team 1 win for real: everybody else's base falls after 7 to 20 seconds, as with `-killme`. The end
  screen then shows the numbers of this game, nothing made up. It also works while `-endscreen` is open: that one closes
  and the real one follows.

## Where the numbers come from

- The match log (`46-matchlog.j`) notes the gold value of every player each 30 seconds, every hero's items, and the
  events: base tiers, hero level 16, fallen bases, who left, key items (as in the result file), the first hero kill,
  sprees of three hero kills and more, three minutes on the hill (until another team takes it), the first and the tenth
  transmute. The last numbers are taken when the winner is declared; what happens behind the end screen does not
  count. A list with too many events leaves out low base tiers first, then hero levels, the hill, sprees and key
  items; fallen bases, leavers and the end are always on it.
- **Gold value** is what the website draws a match with: gold sent to allies less gold taken from them, gold spent on
  upgrades and bases, and the worth of the kills. The prices are written down in `46-matchlog.j`;
  `tests/test_endscreen_data.py` compares them with the object data.
- The units of the scenes belong to the neutral player and are taken away, not killed: they count in no score.
- **Awards:** most own units denied, most transmutes landed, fewest heroes lost (of those who were there for nine tenths of
  the match), most gold sent, most hill gold, most hero kills. Of equals the one with more hero kills wins, then the one with
  fewer heroes lost. The hill pays everybody in a team the same, so that award names the team. An award nobody earned is left
  out.

## The files

| File (`projects/799x/addons/`) | What it does |
|---|---|
| `46-matchlog.j` | the log of the running game |
| `49a-frames.j`, `imports/war3mapImported/FFEnd.fdf` | panels, texts, buttons; the fonts and sizes |
| `49b-endview.j` | the match as the pages read it, from the log or made up |
| `49c-winners.j` | the scene on the hill of gold |
| `49d-endpages.j` | what the pages share |
| `49da-endpage-match.j`, `49db-endpage-teams.j`, `49dc-endpage-stats.j`, `49dd-endpage-awards.j` | one page each |
| `49de-endpages-build.j` | makes the pages and the strip that turns them, and shows one |
| `49e-endshow.j` | the show: who is on which page, the own base, the awards' stage, leaving |

Settings (`project.json`, `winners`): `troops`, the size of the army; `scene`, what surrounds the winners: `city` (a paved
court with columns and statues) or `forest` (a meadow and firs); `no_turtle_for`, the player whose team is shown
without turtles.

The fonts are Alegreya Sans (`fftext.ttf`, `ffbold.ttf`) and Marcellus (`ffhead.ttf`), both under the SIL Open Font
License.

The pictures come from `tools/endscreen/make_skin.py`, the treasure from `tools/hoard/make_hoard.py`.

What the game's own interface demands of changes:

- The game draws only upright rectangles. A sloping edge is a half-filled picture stretched to the slope, one for every
  player's colour (`FF_EP_Paint`).
- A place that reacts to the mouse without a click is a frame with a tooltip (`FF_FR_Spot`): the game shows the tooltip
  only on the computer whose mouse is there, and the page reads from it where the mouse is.
- The game ignores `BlzFrameSetFont` here, so a new text size needs a template in `FFEnd.fdf`.
- The pages hang on `ConsoleUIBackdrop`, whose children may cover the whole width of a wide screen but get no mouse
  clicks. Every button therefore hangs on the game's own interface (`FF_FR_Button`).
- In the corner at the bottom right the game's hidden command buttons still catch the mouse: no button there.
- Taking a whole scene away at once can crash the client, so it goes piece by piece behind a black screen.
