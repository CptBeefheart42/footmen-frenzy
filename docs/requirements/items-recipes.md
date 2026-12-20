# Items, Recipes, Limits & Packhorse

Requirements for item combination recipes, per-hero item limits, combo limits, and
packhorse/courier rules.

```{req} All 19 item recipes combine cleanly on hero pickup
:id: REQ-ITEM-001
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/items_recipes/10-e2e-items-recipes.j, tests/simulation/scenarios/799x_items_recipes.lua

Picking up the final ingredient of any of the 19 item recipes on an eligible hero removes all
required ingredient items and adds the exact combined artifact item.
```

```{req} Per-hero item limits and restricted-hero bans
:id: REQ-ITEM-002
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/items_recipes/10-e2e-items-recipes.j, tests/simulation/scenarios/799x_items_recipes.lua

`Trig_ITEM_limits` enforces per-hero carry caps (1x on 18 single-carry items, 2x on `I006`
and `I009`) and drops restricted items on banned heroes (Escape Dagger `desc` & Demogorgon's
Scepter `I01H` on Blink heroes, `rat9`/`stwa`/`nspi` on Blademaster, `evtl` on Demon Hunter,
`modt` on Ranger, `tret` on Mountain King, `I04A` on Shere-Khan).
```

```{req} Mutually exclusive item combo limits
:id: REQ-ITEM-003
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/items_recipes/10-e2e-items-recipes.j, tests/simulation/scenarios/799x_items_recipes.lua

`Trig_ITEM_combo_limits` enforces pairwise mutual exclusion between Slippers of Agility +25
(`rag1`), Soldier's Mask (`hval`), and Talisman of Evasion (`evtl`).
```

```{req} Pack Horse purchase and pickup restrictions
:id: REQ-ITEM-004
:status: active
:map: 9v3
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/items_recipes/10-e2e-items-recipes.j, tests/simulation/scenarios/799x_items_recipes.lua

Pack Horse (`hrdh`) cannot keep restricted items (`stel`, `tgxp`, `tkno`) purchased directly
from shops (`Trig_ITEM_packhorse_buy` drops them to ground bound to the owning player) and
cannot pick up restricted powerups/tomes/Staff of Teleportation.
```

```{req} Tome and special consumable level restrictions
:id: REQ-ITEM-005
:status: active
:map: 9v3
:priority: P2
:coverage: none

Level-gated tomes and consumables enforce their intended hero-level rules cleanly at max
level (Lv 18).
```
