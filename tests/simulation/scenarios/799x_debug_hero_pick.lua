-- Debug mode and hero picks, one rule (docs/hero-picking.md): a player with a hero who buys picks for a teammate who
-- needs one, otherwise gets an extra hero for themselves. The extra hero never replaces the first and needs no food.
-- The -debug vote (one vote in a small test lobby) switches it on. Default lobby: slots 1 and 2 are team 1.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)
T.chat(1, "-debug")
T.advance(1)

local tavern = Tavern_HeroShop[1]
local heroes = M.heroesIn(tavern)
T.buyUnit(T.unitsOf(1, "eTWP")[1], tavern, heroes[1])
T.advance(1)
local first = udg_herO[1]

T.check("debug mode on: slot 1 keeps a wisp after its pick", function()
    T.ok(HeroPick_DebugMode(), "debug mode for hero picks")
    T.ok(first ~= nil, "slot 1 has its hero")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 still has a wisp")
end)

T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[1], heroes[2])
T.advance(1)
T.check("before the mass nobody needs a hero: the purchase is an extra hero for slot 1", function()
    T.eq(udg_herO[1], first, "the first hero stays udg_herO[1]")
    local extra = T.unitsOf(1, heroes[2])[1]
    T.ok(extra ~= nil and IsUnitInGroup(extra, HeroPick_Extras), "slot 1 has an extra " .. heroes[2])
    T.eq(udg_herO[2], nil, "slot 2 got nothing")
end)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.select(1, Tavern_HeroShop[1])
local forTwo = M.heroesIn(Tavern_HeroShop[1])[1]
local slot1Had = #T.unitsOf(1, forTwo)
T.buyUnit(T.unitsOf(1, "eTWP")[1], Tavern_HeroShop[1], forTwo)
T.advance(1)
T.check("after the mass slot 2 needs a hero: the purchase is slot 2's, not an extra", function()
    T.eq(T.saw(1, "your purchase picks a hero for"), 1, "slot 1 was told whom it is for")
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(forTwo), "slot 2 has " .. forTwo)
    T.eq(#T.unitsOf(1, forTwo), slot1Had, "no new " .. forTwo .. " for slot 1")
end)
