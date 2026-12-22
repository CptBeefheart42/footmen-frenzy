# King of the Hill (KOTH) & Colossals

Requirements for mid-map King of the Hill control and Colossal wave events.

```{req} Captured KOTH hill belongs to capturing player and blocks self-attack
:id: REQ-KOTH-001
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/koth_colossals/10-e2e-koth-colossals.j, tests/simulation/scenarios/799x_koth_colossals.lua, tests/simulation/scenarios/799x_koth_no_self_attack.lua

While neutral, any team can attack the KOTH hill (`koth`). Once captured, the recreated hill
must be owned by `udg_KOTH_Player` (not Neutral Passive) so the `'AKOH'` armor-debuff aura
affects only the holding team, enemy units auto-acquire it, and the holding team and its
allies cannot attack or splash-kill their own hill.
```

```{req} KOTH gold income, reset cap and depletion
:id: REQ-KOTH-002
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/koth_colossals/10-e2e-koth-colossals.j, tests/simulation/scenarios/799x_koth_colossals.lua

Holding the hill pays periodic KOTH gold to active team members, resets to neutral when a
team reaches the per-capture gold reset threshold, escalates hill tiers on schedule, and
disables cleanly when total hill gold is depleted.
```

```{req} Colossal wave spawns, endless Pub timer title and item drops
:id: REQ-KOTH-003
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/koth_colossals/10-e2e-koth-colossals.j, tests/simulation/scenarios/799x_koth_colossals.lua, tests/simulation/scenarios/799x_mode_pro_5colos.lua, tests/simulation/scenarios/799x_mode_pub.lua

Colossals spawn on schedule for the selected mode (fixed count in Pro/Private, endless in
Pub with `FFColo_TimerTitle()` formatting so `" / 0"` never appears) and drop valid items on
death.
```
