# Hero picking (799X)

How a player gets their hero on 799X, in two layers. All of it lives in one block of `projects/799x/src/war3map.j`,
between `// ==== Hero picking core (HeroPick_*)` and `// ==== end of hero picking`.

## The two layers

**The picking core (`HeroPick_*`)** decides and carries out every pick. It knows the heroes (the roster), each team's
pool and the rules. It knows nothing about taverns, shops, buttons or wisps. Asked "may player P pick hero H for
player T?", it answers yes, or no with a sentence the player can read. When the answer is yes, it makes the hero at
T's base and registers it.

**The tavern front end (`Tavern_*`)** is what players see: the Hero and Carry Taverns, the wisp that buys there,
the ally-pick dialog and `-pick`. A sale in a tavern is only a click. The tavern removes the sold unit at once,
wherever the game set it down, and asks the core. Then either the core has given the hero, or the tavern shows the
core's reason. Nothing waits for the sold hero to walk into a region, and nothing depends on the order in which the
game reports the sale and the unit's arrival.

A third, small part (`PickRecord_*`) writes every team's pool and picks into the Quests (F9) and answers `-draft`.

## The picking rules

| Rule | Where |
|---|---|
| A player without a hero who chooses one picks for themselves. | `HeroPick_TargetOf` |
| From the mass start, a player with a hero who chooses one picks for the teammate who needs one: still in the game (away from the keyboard, or a computer), with a living base and no hero. With two such teammates the front end asks which (with Cancel). A player who left gets no hero from anybody. | `HeroPick_TargetOf`, `HeroPick_NeedsAllyPick` |
| A player with a hero and nobody to pick for is refused ("you already have a hero"). Debug mode (the admin's `-debugmode` or the players' `-debug` vote, `HeroPick_DebugMode`): the same rules, except that this case gives the player an extra hero. It does not replace the first, needs no food, and the taverns stay open for them. | `HeroPick_PlayerRefusal`, `HeroPick_RegisterExtra` |
| All Random gives every player a random hero through the core; `-repick` there gives a different eligible hero. With no alternative the current hero and repick are retained. | `Trig_Start_AR_Actions`, the repick command |
| A computer without a hero at the mass start, on a team with no human who could pick for it, gets a random hero its team may take (no Random Hero use spent). Nobody else is ever given a hero they did not pick. | `HeroPick_GiveComputerHeroes` |
| Single Draft: a team picks only from its own pool, each hero once per team. All Pick and All Random: any hero in play. | `HeroPick_HeroRefusal` |
| At most one Support hero (category 5), one Transmute hero (category 11) and one Carry hero (categories 12-18) per team, on every path: own pick, Random Hero, ally pick, All Pick, All Random, computers. Only registered heroes (`udg_herO`) count; a debug-mode extra hero is checked against them like any pick but does not count itself. The admin's `-hero` gives the hero it names without the rules. | `HeroPick_HeroRefusal`, `HeroPick_KindOf`, `HeroPick_KindLimit` |
| Random Hero is part of Public games only, not of Pro or Private games. Its taverns do not stock it there. | `FF_IsPublicGame`, `HeroPick_RandomRefusal` |
| Random Hero draws from the team's pool (Single Draft) and only a hero the team may still take. A team shares 3 Random Hero uses. A Random Hero that finds nothing left is refused and keeps the use. | `HeroPick_Draw`, `HeroPick_RandomRefusal` |
| Food and the hero limit never stop a tavern click. A hero costs 5 food, every player has 10 (room for one more click) and no hero limit, so every refusal comes from the core, with its reason. | `HeroPick_FOOD_CAP`, the map's player setup |

Every picked hero goes through `HeroPick_Register`, whoever picked it and however: own pick, Random Hero, ally pick,
All Random's start and the admin's `-hero`. It sets the owner (Madness: the player across), `udg_herO`,
`udg_tp_kill` and `udg_picked_hero`, then the attributes from the roster, the starting items, the bounty, the place at
the base and the player's name.

## What the core offers

| Call | What it does |
|---|---|
| `HeroPick_Try(picker, target, id)` | The one call a front end makes: player `picker` picks hero `id` (`HeroPick_RANDOM` for Random Hero) for player `target` (themselves or a teammate). Returns `""` when the hero was given, otherwise the reason (then nothing changed). |
| `HeroPick_Refusal(picker, target, id)` | The same question without acting: `""` or the reason. |
| `HeroPick_Available(team, id)` | Whether team `team` may pick hero `id` now: what a front end offers. |
| `HeroPick_RandomRefusal(picker)` | Whether `picker`'s team may use Random Hero now. |
| `HeroPick_NeedsAllyPick(pn)` | Whether a teammate may pick for player `pn`. |
| `HeroPick_TargetOf(picker)` | Whom a hero `picker` chooses now is for; 0 when two teammates need one (ask which). |
| `HeroPick_AlliesInNeed(picker)`, `HeroPick_AllyInNeed(picker, nth)` | The teammates `picker` may pick for. |
| `HeroPick_Draw(team)` | A random hero team `team` may take, each equally likely; 0 when none is left. |
| `HeroPick_Grant(pn, id)` | Makes hero `id` for player `pn` and registers it, without the rules (admin, All Random, tests). |
| `HeroPick_Register(hero, pn)` | Registers a hero that already exists. |
| `HeroPick_AddToPool(team, id)`, `HeroPick_DealPools()` | Fill the Single Draft pools (the mode's start calls them). |
| `HeroPick_AllyPickOpen` | Set by the mass start (`Tavern_OpenAllyPick`). |

## What a new front end must do

A front end that replaces the taverns (a dialog, a chat command, a different shop) needs only this:

1. Offer what `HeroPick_Available(team, id)` allows, and Random Hero when `HeroPick_RandomRefusal(pn) == ""`.
2. On a choice take `target = HeroPick_TargetOf(picker)` (0: ask which of `HeroPick_AllyInNeed(picker, 1)` and
   `(picker, 2)`, with a way to cancel), then call `reason = HeroPick_Try(picker, target, id)`. If `reason != ""`,
   show it to the player. Keep no "picking for" state between clicks: decide at the moment of the choice.
3. If it creates units of its own (a sold hero), remove them before or right after calling the core. Never
   register a hero itself, and never keep the player's own state about who picked what: the core derives it from
   `udg_herO`.

## Activity for the AFK kick

A purchase counts as activity for the player whose unit bought (`league/25-afk.j`). On 799X every player buys with
their own wisp, so a hero picked in a tavern counts for the picker, also when it is for a teammate; the teammate
gets no activity from it. Selecting a tavern (a neutral unit) is no activity.

## Categories

`udg_hero_category` (set in `Trig_set_hero_stats_Actions`) decides. The tooltips' "Category:" line is only text.

| Category | Group | Team limit |
|---|---|---|
| 1-4 | Lead | none |
| 5 | Support | 1 per team |
| 6-7 | Hero Killer | none |
| 8-9 | Caster | none |
| 10 | Summoner | none |
| 11 | Transmute (Falcon, N01C, Pander Prospero, Pirate, Corruptor, Witch Doctor) | 1 per team |
| 12-18 | Carry | 1 per team |
| 0 | not in play this game (No Transmute mode sets 11 to 0; Single Draft sits out one of H04U and O01L) | - |

The limits and the category groups are the constants `HeroPick_MAX_SUPPORTS`, `HeroPick_MAX_TRANSMUTES`,
`HeroPick_MAX_CARRIES`, `HeroPick_RANDOM_USES`, `HeroPick_SUPPORT_CATEGORY`, `HeroPick_TRANSMUTE_CATEGORY`,
`HeroPick_CARRY_FIRST_CATEGORY` and `HeroPick_CARRY_LAST_CATEGORY` at the top of the script, with the kinds
`HeroPick_KIND_SUPPORT`, `HeroPick_KIND_TRANSMUTE` and `HeroPick_KIND_CARRY`. Single Draft deals one Support per team
pool, so there the limit matters when a pool holds more (Mirror mode).

### Known issue: tooltips that name another category

The tooltip of these heroes names a different group than the category the script uses. The script wins. The
tooltips are left as they are for now.

| Hero | Category in the script | Group | Tooltip says |
|---|---|---|---|
| `N00P` Pit Lord | 16 | Carry | Tank |
| `E00A` Jaood | 6 | Hero Killer | Caster |
| `O008` Fox | 18 | Carry | Caster |
| `N01L` Shadow Shifter | 16 | Carry | Caster |
| `H01U` Expohate | 9 | Caster | Carry |
| `N035` Architect | 9 | Caster | Summoner |
| `O00X` Shere Khan | 18 | Carry | Hero Killer |
| `H04U` Medivh | 5 | Support | Healing Wave |

## Single Draft pools are dealt fairly

`HeroPick_DealPools` deals each category separately. It shuffles the category's heroes in play (Fisher-Yates with
`GetRandomInt`), shuffles the four teams the same way, and gives the k-th team the k-th hero. So every team has the
same chance at every hero, whichever team is dealt first, and no hero is in two pools. A category with fewer heroes
than teams leaves the teams dealt last without one. In the current roster every category has at least four heroes in
play, so that does not happen. Mirror mode gives every team the same three heroes (`HeroPick_AddToEveryPool`).

Never use Blizzard's `GetRandomSubGroup` to draw heroes. It sets the chance to pick each unit once (wanted / total)
and does not update it while it walks the group, then forces the last unit when nothing was picked before. Unit k of n
is therefore drawn with chance 1/n * (1 - 1/n)^(k-1), and the last unit gets everything left over (with 6 heroes:
17, 14, 12, 10, 8 and 40 %). The team that drew first from the full group got the favoured hero far more often.
League telemetry of 342 games showed this bias for a third of the heroes. `tests/simulation/scenarios/799x_hero_pool_fair.lua`
deals 2000 pools and checks every team's share of every hero.

## Later: roster file

The roster may later come from a file (for example `projects/799x/heroes.csv`, turned into JASS by the build like the
`FF_CFG_*` settings). The core is ready for that: it reads the roster in one place only, the functions under
"Roster" at the top of the core (`HeroPick_RosterSize`, `HeroPick_RosterHero`, `HeroPick_RosterCategory`,
`HeroPick_EntryInPlay`, `HeroPick_BountyFactor`). These read `udg_hero_type`, `udg_hero_category` and
`MF_HeroDisabled` today. No other core function names a hero code or a category number. A generated roster replaces
the bodies of those functions and nothing else.

## Tests

| What | Where |
|---|---|
| Every one of the 12 players can buy in both of their taverns, in the real game | e2e `hero_taverns` |
| Taverns on their RC6 spots, wisp reach, another team's tavern refused, the sold hero set down 300 away or after the sale | `799x_taverns_team_pool.lua` |
| Carry and Transmute limits through the taverns, ally pick for a computer teammate, a team of computers, no food change | `799x_hero_pick_rules.lua` |
| All Pick: the limits hold, refusals are explained | `799x_hero_pick_rules_ap.lua` |
| One Support per team: own pick, ally pick, Random Hero (never a second Support; refused without spending a use when only Supports are left), a computer team, debug mode | `799x_support_limit.lua` |
| Random Hero from the team pool, never a second Carry, refused without spending a use, 3 shared uses | `799x_random_hero_team_pool.lua` |
| No Random Hero in Pro and Private | `799x_mode_pro.lua`, `799x_mode_priv_sd.lua` |
| Ally pick before and after the mass, the which-teammate dialog and Cancel, leavers | `799x_ally_hero_pick.lua`, `799x-pertav_ally_hero_pick.lua` |
| A teammate's pick is no AFK activity, an own late pick is | `799x_afk_selection.lua` |
| A second hero refused (also while the first one is dead), debug-mode extra hero | `one_hero.lua` |
| All Random gives every player their own hero at their base, `-repick` a new one, the team limits hold | `799x_mode_pub_ar.lua` |
| Debug mode: an extra hero only when no teammate needs one | `799x_debug_hero_pick.lua` |
| Mirror pools | `799x_mirror_pools.lua` |
| Fair pools | `799x_hero_pool_fair.lua` |
| Button cells, no gold or lumber price, no `GetRandomSubGroup` | `tests/test_taverns.py` |
