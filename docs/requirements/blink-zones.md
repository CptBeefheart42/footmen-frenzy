# Blink, Corner Deathzones & Forbidden Areas

Requirements for Blink spells, Escape Dagger (`desc`), corner shop deathzones, and map
boundaries.

```{req} Opposing team entering corner shop deathzone dies without Ankh reincarnation
:id: REQ-BLINK-001
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/blink_zones/10-e2e-blink-zones.j, tests/simulation/scenarios/799x_blink_zones.lua, tests/simulation/scenarios/solo_blink_zones.lua

When an enemy hero or unit blinks (via Blink ability or Escape Dagger) or otherwise enters
any opposing team's corner shop deathzone (`T1..T4_SHOP_KILL_1..3`), it must be stripped of
Ankh of Reincarnation (`ankh`), killed immediately, and never reincarnate.
```

```{req} Own team and allies enter own corner shop safely
:id: REQ-BLINK-002
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/blink_zones/10-e2e-blink-zones.j, tests/simulation/scenarios/799x_blink_zones.lua, tests/simulation/scenarios/solo_blink_zones.lua

Players and their allies blinking into or walking inside their own team's corner shop region
must stay alive and retain any Ankh in their inventory.
```

```{req} Corner shop perimeter pushes enemies back
:id: REQ-BLINK-003
:status: active
:map: both
:priority: P1
:coverage: sim
:tests: tests/simulation/scenarios/799x_blink_zones.lua, tests/simulation/scenarios/solo_blink_zones.lua

Enemy units stepping into any team's shop perimeter block rects (`T1..T4_SHOP_BLOCK_1..7`)
are pushed outward while own-team units pass freely.
```

```{req} Forbidden and off-map areas cannot be blinked into
:id: REQ-BLINK-004
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/blink_zones/10-e2e-blink-zones.j

Casting 1500-range Blink (`A0D5`) from the nearest playable terrain toward any forbidden
region (`TAVERN_AREA`, `HEROshowroom`, `EXILE`, `EXILE_NEW`, `ShowcaseArea`,
`TOURNAMENT_WINNERS`, `OUTSIDEBLOCK1..8`) must never leave a living hero inside that region
in real Warcraft III 3.0 (verified on both 9v3 and Solo).
```

```{req} Post-mass Showroom/Tavern kill trigger and air blocker
:id: REQ-BLINK-005
:status: active
:map: 9v3
:priority: P1
:coverage: sim
:tests: tests/simulation/scenarios/799x_blink_zones.lua

After Mass ends, any non-neutral hero entering `HEROshowroom` or `TAVERN_AREA` is teleported
to its start location and killed, non-hero units are killed, and Phoenix units entering
`Phoenixblock` are pushed east.
```
