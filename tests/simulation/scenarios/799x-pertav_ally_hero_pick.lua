-- Mass-start ally hero pick with per-player taverns (799x-pertav, taverns.per_player = true):
--   - Slot 1 picks their own hero (DraftShop[5] closes).
--   - Slot 2 leaves before mass (DraftShop[6] closes before mass).
--   - At mass start: DraftShop[6] and DraftWisp[2] re-open for teammates; slot 1 selects DraftShop[6],
--     which opens the hero dialog directly for slot 2; slot 1 picks a hero and DraftShop[6] closes cleanly.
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

-- Slot 1 selects slot 2's per-player tavern -> opens hero dialog directly for slot 2.
T.select(1, DraftShop[6])
T.advance(0.1)
local chosenHeroId = FF_AP_btnHero[1 * 16 + 1]
T.ok(#T.buttons(1) >= 2 and chosenHeroId ~= 0, "per-player tavern selection opens hero dialog for slot 2")
T.click(1, FF_AP_btn[1 * 16 + 1])
T.advance(2)

T.check("teammate picks for leaver slot 2 from per-player tavern dialog and tavern closes", function()
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == chosenHeroId, "slot 2 received chosen hero")
    T.eq(DraftShop[6], nil, "slot 2 per-player tavern closed after pick")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "slot 2 wisp removed after pick")
end)
