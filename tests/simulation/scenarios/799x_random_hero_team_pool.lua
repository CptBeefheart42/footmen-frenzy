-- Single Draft's Random Hero draws from the team's own pool: the hero it gives is one the team's Hero or Carry Tavern
-- offered, and it leaves the team's taverns like a bought hero. Default lobby: slots 1 and 2 are team 1.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local function offer(team)
    local set = {}
    for _, shop in ipairs({ DraftShop[team], DraftCarry[team] }) do
        for _, code in ipairs(M.heroesIn(shop)) do set[T.id(code)] = code end
    end
    return set
end

for _, slot in ipairs({ 1, 2 }) do
    local before = offer(1)
    local left = T66_RandomLeft[1]
    T.buyUnit(T.unitsOf(slot, "eTWP")[1], DraftCarry[1], "hTRZ")
    T.advance(1)
    T.check("slot " .. slot .. ": Random Hero comes from team 1's taverns", function()
        local hero = udg_herO[slot]
        T.ok(hero ~= nil, "slot " .. slot .. " has a hero")
        local id = hero and GetUnitTypeId(hero)
        T.ok(id and before[id], "the hero was in team 1's offer: " .. tostring(id and before[id]))
        T.ok(id and not offer(1)[id], "it left team 1's taverns")
        T.eq(T66_RandomLeft[1], left - 1, "one team Random use spent")
    end)
end
