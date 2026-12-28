# Game Modes, Economy, Votekick & League Contract

Requirements for mode selection, gold pooling, leaver handling, votekick, and result files.

```{req} Game mode dialogs and rules (Pub, Pro, Private, Solo Normal/4k)
:id: REQ-MODE-001
:status: active
:map: both
:priority: P0
:coverage: sim
:tests: tests/simulation/scenarios/799x_mode_pub.lua, tests/simulation/scenarios/799x_mode_pro.lua, tests/simulation/scenarios/799x_mode_priv_sd.lua, tests/simulation/scenarios/solo_mode_normal.lua, tests/simulation/scenarios/solo_mode_4k.lua

Host mode selection and player votes configure starting gold, pooling, trading locks, hero
draft mode, and colossal waves accurately (both bot-hosted and human-hosted).
```

```{req} Gold pooling, ally trading and Leaver Gold bar
:id: REQ-MODE-002
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/trade/10-e2e-trade.j, tests/e2e/addons/nopool/10-e2e-nopool.j, tests/e2e/addons/pool_items/10-e2e-pool-items.j, tests/e2e/addons/leaver_bar/10-e2e-leaver-bar.j

Gold pooling (`-pool`), Allies-menu tribute, item-value pool rules, and the Leaver Gold
Split bar obey mode locks and account for gold given/received accurately.
```

```{req} Votekick (-vk) and AFK kick
:id: REQ-MODE-003
:status: active
:map: both
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/afk/10-e2e-afk.j, tests/simulation/scenarios/799x_votekick.lua, tests/simulation/scenarios/799x_votekick_pub.lua, tests/simulation/scenarios/799x_votekick_pro.lua

AFK players are kicked on schedule and `-vk` votekicks respect mode rules and thresholds.
```

```{req} League result and kill-log output contract
:id: REQ-MODE-004
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/observer/10-e2e-observer.j, tests/e2e/addons/ffa/10-e2e-ffa.j, tests/e2e/addons/kd/10-e2e-kd.j, tests/e2e/addons/solo/10-e2e-solo.j

Both maps write `format,2` result files and kill logs matching `docs/result-contract.md`
across full games, disconnects, and observer slots.
```

```{req} The observers' minimap picture fits the building dots
:id: REQ-MODE-005
:status: active
:map: 9v3
:priority: P2
:coverage: e2e
:tests: tests/e2e/addons/observer_minimap/10-e2e-observer-minimap.j, tests/simulation/scenarios/799x_minimap_observer.lua, tests/simulation/scenarios/799x_minimap_player.lua, tests/test_observer_minimap.py

An observer's camera reaches the whole playable area, so their minimap covers more of the map than
a player's. Observers see a terrain picture of that larger area; players keep the map's own.
```
