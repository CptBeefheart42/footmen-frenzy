-- The AFK kick counts only selections of the player's own units: the map selects shops for the players (799X selects
-- the team's draft tavern for everyone at the start of a draft), and a selection the map makes is not the player's.
-- Private, so the kick comes 15 s after the mass. Slot 2 only "selects" a neutral shop and has a teammate pick a hero
-- for them at mass (which must not count as slot 2's own activity), so slot 2 is still removed; slot 4 selects its own
-- footman and picks a hero via Tavern_Wisp after mass (so activity comes solely from the footman selection) and stays.
local M = require("modes")
M.boot()
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)
T.pickHero(1)
local shop = T.unit(PLAYER_NEUTRAL_PASSIVE + 1, "ntav")
T.select(2, shop)
T.select(4, T.unit(4, T.footman()))

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
-- Teammate picks for slot 2 at mass; slot 4 also hires after mass (eTWP after mass does not mark presence).
local t1, t2 = Tavern_HeroShop[1], Tavern_HeroShop[2]
T.buyUnit(T.unitsOf(2, "eTWP")[1], t1, M.heroesIn(t1)[1])
T.buyUnit(T.unitsOf(4, "eTWP")[1], t2, M.heroesIn(t2)[1])
T.advance(16)
T.check("selecting a neutral shop and receiving an ally hero pick is no activity: the player is removed", function()
    T.ok(udg_herO[2] ~= nil, "slot 2 received a hero via ally pick")
    T.eq(T.result(2), "defeat", "the map's verdict for slot 2")
end)
T.check("selecting an own unit is activity: the player stays", function()
    T.ok(udg_herO[4] ~= nil, "slot 4 has a hero")
    T.eq(T.result(4), nil, "the map's verdict for slot 4")
end)
