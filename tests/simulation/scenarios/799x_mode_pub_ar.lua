-- Public with All Random voted (fast-track early-finish): every player receives a random hero of their own.
local M = require("modes")
M.boot()
M.startPub(false, "AR")
local gold = T.gold(1)

M.checkStart(gold, 100)
T.advance(1)
T.check("every player has a hero", function()
    for _, slot in ipairs({ 1, 2, 4 }) do
        local n = 0
        for _, u in ipairs(T.unitsOf(slot)) do if IsUnitType(u, UNIT_TYPE_HERO) then n = n + 1 end end
        T.eq(n, 1, "heroes of slot " .. slot)
    end
end)
T.check("every player's hero is registered at their base, and no two players share a hero", function()
    local seen = {}
    for _, slot in ipairs({ 1, 2, 4 }) do
        local hero = udg_herO[slot]
        T.ok(hero ~= nil and udg_tp_kill[slot], "slot " .. slot .. " registered")
        local id = hero and GetUnitTypeId(hero)
        T.ok(id and not seen[id], "slot " .. slot .. "'s hero is its own: " .. tostring(id and T.str(id)))
        if id then seen[id] = true end
        local start = GetPlayerStartLocation(T.player(slot))
        T.ok(hero and math.abs(GetUnitX(hero) - GetStartLocationX(start)) < 1, "slot " .. slot .. "'s hero at its base")
    end
end)
local before = udg_herO[1]
T.chat(1, "-repick")
T.advance(1)
T.check("-repick in All Random: a new random hero, registered at the base", function()
    T.ok(before and before.removed, "the old hero is gone")
    T.ok(udg_herO[1] ~= nil and udg_herO[1] ~= before and udg_tp_kill[1], "slot 1 has a new registered hero")
    local heroes = 0
    for _, u in ipairs(T.unitsOf(1)) do if IsUnitType(u, UNIT_TYPE_HERO) then heroes = heroes + 1 end end
    T.eq(heroes, 1, "one hero")
end)
T.advance(20)
T.flush()
M.checkModes({ sel = 1, pub = 1, inhouse = 0, pro = 0 })
