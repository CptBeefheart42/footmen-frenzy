-- Mirror Single Draft ("MM"): every team gets the same pool of three heroes, picks from it in its own taverns, and
-- each team may take each of them once.
local M = require("modes")
M.boot()
udg_mode_mirror = true
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

T.check("every team has the same pool of three heroes", function()
    for team = 1, 4 do
        T.eq(HeroPick_PoolSize[team], 3, "team " .. team .. " pool size")
        for i = 1, 3 do T.eq(HeroPick_PoolHero(team, i), HeroPick_PoolHero(1, i), "team " .. team .. " hero " .. i) end
    end
end)

local hero = T.str(HeroPick_PoolHero(1, 1))
local shop = HeroPick_IsCarry(FourCC(hero)) and Tavern_CarryShop or Tavern_HeroShop
T.buyUnit(T.unitsOf(1, "eTWP")[1], shop[1], hero)
T.buyUnit(T.unitsOf(4, "eTWP")[1], shop[2], hero)
T.advance(1)
T.check("both teams may take the same hero", function()
    T.eq(GetUnitTypeId(udg_herO[1]), FourCC(hero), "slot 1 has " .. hero)
    T.eq(GetUnitTypeId(udg_herO[4]), FourCC(hero), "slot 4 has " .. hero)
    T.ok(HeroPick_HeroRefusal(1, FourCC(hero)) ~= "", "team 1 may not take it twice")
end)
