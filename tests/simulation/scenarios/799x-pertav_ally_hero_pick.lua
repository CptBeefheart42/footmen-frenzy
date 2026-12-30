-- Ally hero pick with per-player taverns (799x-pertav, taverns.per_player = true):
--   - Slot 1 picks their own hero: their taverns close.
--   - Slot 2 stays away without a hero, slot 3 leaves before the mass.
--   - Slot 3's own taverns close, and slot 1's taverns open immediately so slot 1 can pick for leaver slot 3 before
--     the mass. Once slot 3 has a hero, slot 1's taverns close again.
--   - At the mass start slot 1's own taverns open again: what slot 1 buys there is slot 2's hero. Selecting slot 2's
--     tavern selects slot 1's own.
--   - Once slot 2 has a hero every per-player tavern of the team closes.
local M = require("modes")
T.lobby({
    [1] = { name = "PerTavOne" },
    [2] = { name = "PerTavAway" },
    [3] = { name = "PerTavLeaver" },
    [4] = { name = "PerTavEnemy" },
})
T.boot()
T.advance(2)
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)

local h1 = M.heroesIn(Tavern_HeroShop[5])[1]
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[5], h1), "slot 1 picks " .. tostring(h1))
T.leave(3)
T.advance(2)

T.check("before the mass: leaver slot 3's tavern closes and slot 1's opens immediately to pick for them", function()
    T.eq(Tavern_HeroShop[7], nil, "leaver slot 3 tavern closed")
    T.eq(T.unitsOf(3, "eTWP")[1], nil, "no wisp for leaver slot 3")
    T.ok(Tavern_HeroShop[6] ~= nil, "slot 2 tavern stands")
    T.ok(Tavern_HeroShop[5] ~= nil, "slot 1 tavern open to pick for leaver slot 3")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 has a wisp")
    T.eq(T.saw(1, "PerTavLeaver left without a hero"), 1, "team 1 is told")
    local forLeaver = M.heroesIn(Tavern_HeroShop[5])[1]
    T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[5], forLeaver) ~= nil, "slot 1 buys " .. tostring(forLeaver) .. " for slot 3")
    T.advance(1)
    T.ok(udg_herO[3] ~= nil and GetUnitTypeId(udg_herO[3]) == FourCC(forLeaver), "leaver slot 3 received the hero")
    T.eq(Tavern_HeroShop[5], nil, "slot 1 tavern closed again before mass")
end)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)

T.check("at the mass start: slot 1's taverns open to pick for slot 2", function()
    T.eq(HeroPick_AllyPickOpen, true, "ally-pick open")
    T.ok(Tavern_HeroShop[5] ~= nil, "slot 1's tavern open again")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 has a wisp")
    T.eq(Tavern_HeroShop[7], nil, "no tavern for leaver slot 3")
    T.eq(T.unitsOf(3, "eTWP")[1], nil, "no wisp for leaver slot 3")
    T.eq(udg_herO[2], nil, "no forced random hero for slot 2")
end)

T.select(1, Tavern_HeroShop[6])
T.advance(0.5)
T.check("selecting slot 2's tavern selects slot 1's own and says whom a purchase is for", function()
    T.eq(#T.buttons(1), 0, "no dialog")
    T.eq(T.saw(1, "your purchase picks a hero for PerTavAway"), 1, "told")
end)
local chosen = M.heroesIn(Tavern_HeroShop[5])[1]
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[5], chosen) ~= nil, "slot 1 buys " .. tostring(chosen))
T.advance(2)

T.check("the hero is slot 2's and every per-player tavern of the team closes", function()
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(chosen), "slot 2 received the hero")
    T.ok(udg_herO[3] ~= nil, "leaver slot 3 kept its hero")
    T.eq(Tavern_HeroShop[6], nil, "slot 2 per-player tavern closed after the pick")
    T.eq(Tavern_HeroShop[5], nil, "slot 1 per-player tavern closed again")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "slot 2 wisp removed after the pick")
end)
