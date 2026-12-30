# Hero Picking, Skills & Lifecycle

Requirements for hero selection, team pools, abilities, and hero lifecycle commands.

```{req} Every seat can reach and buy from its team Hero and Carry Taverns
:id: REQ-HERO-001
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/hero_taverns/10-e2e-hero-taverns.j, tests/simulation/scenarios/799x_taverns_team_pool.lua

Every playing seat's hero-selection wisp is within reach of both its Hero Tavern and Carry
Tavern, cannot buy from another team's taverns, and obeys team Carry and category limits.
```

```{req} Hero picking modes (SD, AP, AR), team pools and -repick
:id: REQ-HERO-002
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/hero_lifecycle/10-e2e-hero-lifecycle.j, tests/e2e/addons/hero_pick_for/10-e2e-hero-pick-for.j, tests/simulation/scenarios/799x_hero_lifecycle.lua, tests/simulation/scenarios/799x_hero_pick_rules.lua, tests/simulation/scenarios/799x_hero_pick_rules_ap.lua, tests/simulation/scenarios/799x_random_hero_team_pool.lua, tests/simulation/scenarios/799x_hero_pool_fair.lua

Single Draft, All Pick, and All Random respect category/carry limits, team pools, Random
Hero 3-use caps, and All Random `-repick` must never roll the exact same hero back.
```

```{req} Hero abilities cast cleanly without WC3 3.0 crashes or broken dummies
:id: REQ-HERO-003
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/skills/10-e2e-skills.j, tests/e2e/addons/kill_credit/10-e2e-kill-credit.j

Every playable hero's abilities (levels 1–6) cast in real Warcraft III 3.0 without crashing,
spawning invalid unit rawcodes, or breaking spell-dummy kill credit.
```

```{req} Hero -swap, revive timers, bounty scaling and creep limits
:id: REQ-HERO-004
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/hero_lifecycle/10-e2e-hero-lifecycle.j, tests/simulation/scenarios/799x_hero_lifecycle.lua

Allied `-swap` exchanges heroes cleanly before swap ends, dead heroes revive on the expected
timer, hero bounty scales as specified, and `limit_amount_of_creeps` enforces per-team creep
caps.
```

```{req} Single zoom UI initialization
:id: REQ-HERO-005
:status: active
:map: 9v3
:priority: P2
:coverage: e2e
:tests: tests/e2e/addons/hero_lifecycle/10-e2e-hero-lifecycle.j, tests/simulation/scenarios/799x_hero_lifecycle.lua

`zoom_Init()` runs exactly once so `-zoom` prints once and creates a single zoom slider UI
frame per client.
```

```{req} A hero never gets stuck in an ally's zeppelin
:id: REQ-HERO-006
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/zeppelin/10-e2e-zeppelin.j, tests/simulation/scenarios/799x_zeppelin_passengers.lua

An ally's hero rides along in a zeppelin while its owner shares control with them. When the owner
stops sharing, the hero is let out within a second: below the zeppelin, or where they boarded when
nobody can stand below it.
```
