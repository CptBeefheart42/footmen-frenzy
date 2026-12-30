-- The AFK kick counts only what a player does themselves. Selecting a neutral shop is no activity (the map selects
-- shops for the players), and neither is getting a hero from a teammate; buying is, for the player whose unit bought:
-- a hero a player picks for themselves after the mass counts for them.
-- Private, so the kick comes 15 s after the mass. Slot 2 only selects a neutral shop and gets a hero from slot 1
-- after the mass: still removed. Slot 4 does nothing before the mass and picks their own hero after it: stays.
local M = require("modes")
M.boot()
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)
T.pickHero(1)
T.select(2, T.unit(PLAYER_NEUTRAL_PASSIVE + 1, "ntav"))

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[1], M.heroesIn(Tavern_HeroShop[1])[1])
T.buyUnit(T.unitsOf(4, "eTWP")[1], Tavern_HeroShop[2], M.heroesIn(Tavern_HeroShop[2])[1])
T.advance(16)
T.check("selecting a neutral shop and receiving a teammate's pick is no activity: the player is removed", function()
    T.ok(udg_herO[2] ~= nil, "slot 2 received a hero from slot 1")
    T.eq(T.result(2), "defeat", "the map's verdict for slot 2")
end)
T.check("picking one's own hero after the mass is activity: the player stays", function()
    T.ok(udg_herO[4] ~= nil, "slot 4 has a hero")
    T.eq(FF_afk_presentBy[4], "sell", "slot 4 counted present by the purchase")
    T.eq(T.result(4), nil, "the map's verdict for slot 4")
end)
