# Bases, Tech Upgrades, Overdrive & Towers

Requirements for base progression, troop spawning, Overdrive, and base defense towers.

```{req} Base tier upgrades and tech-delay unlocks
:id: REQ-BASE-001
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/bases_tech/10-e2e-bases-tech.j, tests/simulation/scenarios/799x_bases_tech.lua

Players cannot upgrade to Tier 1 or Tier 3 before their respective tech-delay timers expire;
once unlocked, bases across all playable races upgrade cleanly from Tier 0 through Tier 3
and spawn the expected troop types.
```

```{req} Overdrive doubles spawns for its owner only
:id: REQ-BASE-002
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/bases_tech/10-e2e-bases-tech.j, tests/simulation/scenarios/799x_overdrive_upgrade.lua, tests/simulation/scenarios/solo_overdrive.lua

Activating Overdrive (`A082`) doubles spawn output exclusively for the activating player for
its duration and restores normal spawn count cleanly on expiry without disturbing other
players.
```

```{req} Tower fire, deny credit and build rules
:id: REQ-BASE-003
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/towerfire/10-e2e-towerfire.j, tests/simulation/scenarios/799x_deny_tower.lua

Base towers fire on enemies in range, credit tower denies accurately, and respect base
building rules.
```
