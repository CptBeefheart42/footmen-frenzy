-- Single Draft's Random Hero (Public games) draws from the team's own pool: the hero it gives is one the team's Hero
-- or Carry Tavern offered, it leaves the team's taverns like a bought hero, and the team shares 3 uses. It never gives
-- a second Carry or Transmute hero, and when nothing the team may take is left it refuses without spending a use.
-- Default lobby: slots 1 and 2 are team 1.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local function offer(team)
    local set = {}
    for _, shop in ipairs({ Tavern_HeroShop[team], Tavern_CarryShop[team] }) do
        for _, code in ipairs(M.heroesIn(shop)) do set[T.id(code)] = code end
    end
    return set
end

T.check("Public game: Random Hero is in the Carry Tavern", function()
    T.ok(FF_IsPublicGame(), "a Public game")
    T.ok(M.stocks(Tavern_CarryShop[1], "hTRZ"), "team 1's Carry Tavern sells Random Hero")
end)

for _, slot in ipairs({ 1, 2 }) do
    local before = offer(1)
    local left = HeroPick_RandomLeft[1]
    T.buyUnit(T.unitsOf(slot, "eTWP")[1], Tavern_CarryShop[1], "hTRZ", { dx = 250 })
    T.advance(1)
    T.check("slot " .. slot .. ": Random Hero comes from team 1's taverns", function()
        local hero = udg_herO[slot]
        T.ok(hero ~= nil, "slot " .. slot .. " has a hero")
        local id = hero and GetUnitTypeId(hero)
        T.ok(id and before[id], "the hero was in team 1's offer: " .. tostring(id and before[id]))
        T.ok(id and not offer(1)[id], "it left team 1's taverns")
        T.eq(HeroPick_RandomLeft[1], left - 1, "one team Random use spent")
        T.eq(#T.unitsOf(slot, "hTRZ"), 0, "no Random Hero unit left behind")
    end)
end

-- Many draws for team 1 as it stands: never a hero the team may not take.
T.check("Random Hero never draws a hero the team may not take", function()
    for _ = 1, 300 do
        local id = HeroPick_Draw(1)
        T.ok(id ~= 0, "a hero is left")
        T.eq(HeroPick_HeroRefusal(1, id), "", "drawable: " .. T.str(id))
        if HeroPick_TeamKindCount(1, HeroPick_KIND_CARRY) >= 1 then
            T.ok(not HeroPick_IsCarry(id), "no second carry")
        end
    end
end)

-- Team 1's pool cut down to heroes it may not take (its own heroes, and a second carry or transmute): Random Hero
-- refuses and keeps the use.
T.check("nothing left to draw: Random Hero refuses and the team keeps its use", function()
    local size = HeroPick_PoolSize[1]
    local saved = {}
    for i = 1, size do saved[i] = HeroPick_PoolHero(1, i) end
    HeroPick_PoolSize[1] = 0
    HeroPick_AddToPool(1, GetUnitTypeId(udg_herO[1]))
    HeroPick_AddToPool(1, GetUnitTypeId(udg_herO[2]))
    T.eq(HeroPick_Draw(1), 0, "nothing to draw")
    local left = HeroPick_RandomLeft[1]
    T.ok(HeroPick_RandomRefusal(1):find("keeps its Random Hero use", 1, true), "refused with the reason")
    T.eq(HeroPick_RandomLeft[1], left, "the use is kept")
    HeroPick_PoolSize[1] = 0
    for i = 1, size do HeroPick_AddToPool(1, saved[i]) end
end)

T.check("the team's 3 uses are shared: the fourth is refused", function()
    HeroPick_RandomLeft[1] = 0
    local reason = HeroPick_RandomRefusal(1)
    T.ok(reason:find("used its 3 Random Hero picks", 1, true), "refused: " .. reason)
end)
