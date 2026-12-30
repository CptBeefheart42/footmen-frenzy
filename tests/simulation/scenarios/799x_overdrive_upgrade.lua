-- The Overdrive upgrade on the main map. At 7:00 every player gets R00F, which unlocks Overdrive (R009) at the team's
-- Upgrades Shop (n003). Researching it gives the base of every player in that team the Overdrive ability ('A082'):
-- cast, it doubles its owner's spawns for 45 s; a new or upgraded base keeps the ability. There is no Overdrive mode
-- on this map: nobody gets Overdrive without researching it.
--
-- Spawns are counted over whole cycles (8 s for the footman, spawn index 0) after the mass bonus waves are over.
-- The counted footmen are removed after each window so nobody reaches the unit cap.
local M = require("modes")
local SLOTS = { 1, 2, 4 }    -- the standard lobby: 1 and 2 allied, 4 the enemy
local CYCLE = 8.00
local OVERDRIVE = 45.00
local A082 = T.id("A082")

local function clearSpawns()
    for _, slot in ipairs(SLOTS) do
        for _, u in ipairs(T.unitsOf(slot)) do
            if u.typeId == udg_spawn_unit[0] then RemoveUnit(u) end
        end
    end
end

--- Plays `cycles` spawn cycles and returns { [slot] = footmen spawned per cycle }.
local function spawnsPerCycle(cycles)
    clearSpawns()
    T.advance(cycles * CYCLE)
    local out = {}
    for _, slot in ipairs(SLOTS) do
        local n = 0
        for _, u in ipairs(T.unitsOf(slot)) do
            if u.typeId == udg_spawn_unit[0] then n = n + 1 end
        end
        out[slot] = n // cycles
    end
    clearSpawns()
    return out
end

local function advanceTo(t) T.advance(t - TimerGetElapsed(FF_gameTimer)) end
local function hasOverdrive(slot) return GetUnitAbilityLevel(udg_base[slot], A082) > 0 end

M.boot()
M.startPro()
T.advance(10)
T.pickHeroes()
advanceTo(7 * 60 - 5)
local unlockedEarly = GetPlayerTechCount(T.player(1), T.id("R00F"), true) > 0
advanceTo(7 * 60 + 1)

T.check("Overdrive is unlocked for everyone at 7:00, and no mode hands it out", function()
    T.ok(not unlockedEarly, "R00F before 7:00")
    for _, slot in ipairs(SLOTS) do
        T.ok(GetPlayerTechCount(T.player(slot), T.id("R00F"), true) > 0, "R00F for slot " .. slot)
        T.ok(not hasOverdrive(slot), "no Overdrive on slot " .. slot .. "'s base before the research")
    end
    T.ok(not udg_mode_overdrive, "udg_mode_overdrive")
end)

T.research(T.unitsOf(1, "n003")[1], "R009")
T.check("researching Overdrive at the Upgrades Shop gives the whole team's bases the ability", function()
    T.ok(hasOverdrive(1), "Overdrive on slot 1's base (researched it)")
    T.ok(hasOverdrive(2), "Overdrive on slot 2's base (slot 1's ally)")
    T.ok(not hasOverdrive(4), "no Overdrive on slot 4's base (the enemy)")
end)

local normal = spawnsPerCycle(3)
T.cast(udg_base[1], "A082")
local cast = TimerGetElapsed(FF_gameTimer)
local during = spawnsPerCycle(2)
advanceTo(cast + OVERDRIVE + 1)
local after = spawnsPerCycle(3)

T.check("Overdrive doubles its owner's spawns for 45 s, nobody else's", function()
    for _, slot in ipairs(SLOTS) do T.eq(normal[slot], 1, "slot " .. slot .. " per cycle before") end
    T.eq(during[1], 2 * normal[1], "slot 1 per cycle during its Overdrive (twice its normal)")
    T.eq(during[2], normal[2], "slot 2 per cycle (its normal)")
    T.eq(during[4], normal[4], "slot 4 per cycle (its normal)")
    for _, slot in ipairs(SLOTS) do T.eq(after[slot], normal[slot], "slot " .. slot .. " per cycle after") end
end)

local base = udg_base[1]
UnitRemoveAbility(base, A082)
T.upgrade(base, "h00W")
T.check("an upgraded base keeps Overdrive", function()
    T.ok(hasOverdrive(1), "Overdrive on slot 1's upgraded base")
end)
