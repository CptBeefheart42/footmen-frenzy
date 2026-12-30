# The end screen (799X)

When a game is won, a show of five pages opens for everybody instead of the map's plain victory or defeat window:

| Page | What it shows |
|---|---|
| Winners | the winning heroes on a hill of gold, their army behind them (the troops of those who got further than footmen), the beaten heroes on the floor in front |
| Match | every player's share of the gold value from start to end, in the players' colours, with the match's moments |
| Teams | the four teams side by side, and the player's own numbers beside their rebuilt base |
| Stats | everybody's numbers in one table; a click on a player shows what they were best at |
| Awards | up to six awards on towers, on each the hero of the player who won it |

The pages turn by themselves. A click on a tab or button takes over for that player only. The last page stays until the
player clicks "Leave game"; nobody is sent out after a time limit. Only the league's bots still get the map's own end
window, because they leave by themselves.

While the show is on, nothing in the game behind it can be selected or commanded, neither with the mouse nor with the hero
and group keys.

## Try it out

The commands work once debug mode is on (`-debug`, in the first minutes of the game, never in a game an EFL bot hosts):

- `-endscreen 3` shows the end screen with a made-up match that team 3 won, in the running game. Players who are in the
  game keep their name, hero and troops. "Back to the game" ends it for everybody.
- `-endgame 1` makes team 1 win for real: everybody else's base falls after 7 to 20 seconds, as with `-killme`. The end
  screen then shows the numbers of this game, nothing made up. It also works while `-endscreen` is open: that one closes
  and the real one follows.

## Where the numbers come from

- The match log (`46-matchlog.j`) notes the gold value of every player each 30 seconds, and the moments: first hero kill,
  sprees of three hero kills and more, three minutes on the hill, the first and the tenth transmute, who left, which
  team fell. The last numbers are taken when the winner is declared; what happens behind the end screen does not count.
- **Gold value** is what the website draws a match with: gold sent to allies less gold taken from them, gold spent on
  upgrades and bases, and the worth of the kills. The prices are written down in `46-matchlog.j`;
  `tests/test_endscreen_data.py` compares them with the object data.
- **Awards:** most own units denied, most transmutes landed, fewest heroes lost (of those who played at least half the
  match), most gold sent, most hill gold, most hero kills. Of equals the one with more hero kills wins. An award nobody
  earned is left out.

## The files

| File (`projects/799x/addons/`) | What it does |
|---|---|
| `46-matchlog.j` | the log of the running game |
| `49a-frames.j`, `imports/war3mapImported/FFEnd.fdf` | panels, texts, buttons; the fonts and sizes |
| `49b-endview.j` | the match as the pages read it, from the log or made up |
| `49c-winners.j` | the scene on the hill of gold |
| `49d-endpages.j` | the pages |
| `49e-endshow.j` | the show: who is on which page, the own base, the awards' stage, leaving |

Settings (`project.json`, `winners`): `troops`, the size of the army; `no_turtle_for`, the player whose team is shown
without turtles.

The fonts are Alegreya Sans (`fftext.ttf`, `ffbold.ttf`) and Marcellus (`ffhead.ttf`), both under the SIL Open Font
License.

What the game's own interface demands of changes:

- The game ignores `BlzFrameSetFont` here, so a new text size needs a template in `FFEnd.fdf`.
- The pages hang on `ConsoleUIBackdrop`, whose children may cover the whole width of a wide screen but get no mouse
  clicks. Every button therefore hangs on the game's own interface (`FF_FR_Button`).
- In the corner at the bottom right the game's hidden command buttons still catch the mouse: no button there.
- Taking a whole scene away at once can crash the client, so it goes piece by piece behind a black screen.
