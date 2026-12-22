-- Solo Hero Draft Tavern ('nTDP', Next Page 'hTNP') and Hero Altar ('hhou', 'h02U'/'h02V' Next/Prev Page).
-- req: REQ-SHOP-001 REQ-HERO-001
local M = require("modes")
M.boot()
M.pick("4k")
T.advance(10)

T.check("Solo Draft Hero Tavern (nTDP) spawns and Next Page (hTNP) cycles DraftPage cleanly", function()
    local shop = DraftShop[1]
    T.ok(shop ~= nil, "Team 1 DraftShop (nTDP) spawned while player has no hero")
    T.eq(DraftPage[1], 0, "DraftShop starts on page 0")
    local page0Hero = DraftShown[10]
    T.ok(page0Hero ~= 0, "page 0 has stocked heroes")
    local wisp = DraftWisp[1]
    T.ok(wisp ~= nil, "Team 1 DraftWisp exists")

    -- Buy Next Page ('hTNP'): advances DraftPage[1] -> 1, updates DraftShown[10], leaves no stray dummy.
    local dummy = T.buyUnit(wisp, shop, "hTNP")
    T.ok(not dummy.alive, "hTNP dummy removed immediately")
    T.eq(DraftPage[1], 1, "DraftPage advanced to 1")
    T.ok(DraftShown[10] ~= page0Hero, "page 1 stocks different heroes than page 0")
end)

T.check("Solo Hero Altar (hhou) populates 2 pages, flips with h02U/h02V without shop-page interference, and enforces 2-hero cap", function()
    local altar = CreateUnit(Player(0), T.id("hhou"), -2400, 2200, 270)
    -- Wait for the 1.0s Trig_altar_hero_stock_Scan timer to populate the altar.
    T.advance(1.5)
    local key = GetHandleId(altar)
    T.eq(LoadInteger(GST_Hash, key, 900), 1, "Altar starts on page 1")

    -- Flip page 1 -> 2 using 'h02U' (reused ID from Creep Shop; Trig_page_system must ignore 'hhou').
    local d1 = T.buyUnit(udg_base[1], altar, "h02U")
    T.ok(not d1.alive, "h02U dummy removed by altar handler")
    T.eq(LoadInteger(GST_Hash, key, 900), 2, "Altar flipped to page 2")

    -- Flip page 2 -> 1 using 'h02V'.
    local d2 = T.buyUnit(udg_base[1], altar, "h02V")
    T.ok(not d2.alive, "h02V dummy removed by altar handler")
    T.eq(LoadInteger(GST_Hash, key, 900), 1, "Altar flipped back to page 1")

    -- Buy 2 heroes from the altar (allowed before 30:00), then verify 3rd is rejected.
    SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_FOOD_CAP, 30)
    local h1 = T.buyUnit(udg_base[1], altar, "E00E")
    local h2 = T.buyUnit(udg_base[1], altar, "N027")
    T.ok(h1.alive and h2.alive, "first two altar heroes allowed before 30:00")
    T.eq(udg_altar_hero_purchases[1], 2, "purchase counter incremented to 2")
    local h3 = T.buyUnit(udg_base[1], altar, "E00E")
    T.ok(not h3.alive, "third altar hero blocked before 30:00")
    T.eq(udg_altar_hero_purchases[1], 2, "purchase counter stays 2 after blocked 3rd buy")
end)
