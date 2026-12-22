# Shops & Page Navigation

Requirements for neutral creep and item shops across all pages.

```{req} Shop page arrows switch selection cleanly
:id: REQ-SHOP-001
:status: active
:map: both
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/shops/10-e2e-shops.j, tests/simulation/scenarios/solo_tavern_paging.lua

Buying a Next Page or Previous Page selector unit (`h02U`, `h02V`, `h037`, `h038`, etc.)
from a multi-page shop (Creep Shop, Artifacts Shop) must immediately clear the player's
selection, select the target shop page for that player, and remove the dummy selector unit
with zero stray units left on the map.
```

```{req} Every offered creep and item is purchasable in real WC3 3.0
:id: REQ-SHOP-002
:status: active
:map: 9v3
:priority: P0
:coverage: e2e
:tests: tests/e2e/addons/shops/10-e2e-shops.j

Every reachable gameplay shop must have a valid placed unit, be selectable, and sell 100%
of the creeps (`useu`) and items (`usei`) listed on its command card (including page 2
accessed via the real page-arrow button) without missing custom rawcodes or broken stock.
```

```{req} Team shop visibility and reach
:id: REQ-SHOP-003
:status: active
:map: 9v3
:priority: P1
:coverage: sim
:tests: tests/simulation/scenarios/799x_team_shops.lua

Each team's corner shop cluster is accessible to that team's heroes and enforces team-shop
rules cleanly.
```

```{req} Solo shop parity
:id: REQ-SHOP-004
:status: active
:map: solo
:priority: P1
:coverage: e2e
:tests: tests/e2e/addons/shops/10-e2e-shops.j, tests/simulation/scenarios/solo_tavern_paging.lua

All reachable gameplay shops and page arrows in Solo must also be verified end-to-end in
real Warcraft III 3.0.
```
