-- Mass-start ally hero pick with per-player taverns (799x-pertav, taverns.per_player = true):
--   - Slot 1 picks their own hero (DraftShop[5] closes).
--   - Slot 2 leaves before mass (DraftShop[6] closes before mass).
--   - At mass start: DraftShop[6] and DraftWisp[2] re-open for teammates; slot 1 selects DraftShop[6], which starts
--     a pick for slot 2: slot 1's own taverns open again, the hero slot 1 buys there is slot 2's, and both players'
--     taverns close cleanly.
local M = require("modes")
local lobby = {
    [1] = { name = "PerTavOne" },
    [2] = { name = "PerTavLeaver" },
    [4] = { name = "PerTavEnemy" },
}
T.lobby(lobby)
T.boot()
T.advance(2)
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)

-- Slot 1 picks their own hero from DraftShop[5].
local h1 = M.heroesIn(DraftShop[5])[1]
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], DraftShop[5], h1), "slot 1 picks " .. tostring(h1))
T.advance(2)

-- Slot 2 leaves before mass without picking a hero.
T.leave(2)
T.advance(2)

T.check("before mass: slot 1's tavern is closed and leaver slot 2's per-player tavern is closed", function()
    T.eq(DraftShop[5], nil, "slot 1 tavern closed")
    T.eq(DraftShop[6], nil, "leaver slot 2 tavern closed before mass")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "leaver slot 2 wisp gone before mass")
end)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)

T.check("at mass start: leaver slot 2's per-player tavern and wisp open for teammates", function()
    T.eq(FF_AutoPick_allyOpen, true, "ally-pick open")
    T.ok(DraftShop[6] ~= nil, "slot 2 per-player tavern opened")
    T.ok(T.unitsOf(2, "eTWP")[1] ~= nil, "slot 2 wisp spawned")
    T.eq(udg_herO[2], nil, "no forced random hero for slot 2")
    T.eq(udg_herO[4], nil, "no forced random hero for slot 4")
end)

-- Slot 1 selects slot 2's per-player tavern: a pick for slot 2 in slot 1's own taverns.
T.select(1, DraftShop[6])
T.advance(0.5)
T.check("selecting the ally's tavern starts a pick for them in slot 1's own taverns", function()
    T.eq(#T.buttons(1), 0, "no dialog")
    T.ok(DraftPicking[1] and FF_AP_target[1] == 2, "slot 1 picks for slot 2")
    T.ok(DraftShop[5] ~= nil and DraftCarry[5] ~= nil, "slot 1's taverns open again")
end)
local chosen = M.heroesIn(DraftShop[5])[1]
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], DraftShop[5], chosen) ~= nil, "slot 1 buys " .. tostring(chosen))
T.advance(2)

T.check("the hero is slot 2's and every per-player tavern closes", function()
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(chosen), "slot 2 received the hero")
    T.eq(DraftShop[6], nil, "slot 2 per-player tavern closed after pick")
    T.eq(DraftShop[5], nil, "slot 1 per-player tavern closed again")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "slot 2 wisp removed after pick")
end)
