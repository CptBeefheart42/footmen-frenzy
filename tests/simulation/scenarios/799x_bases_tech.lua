-- Bases, tech-delay unlocks, all-race T1-T5 upgrades + race-switch spawns in 9v3.
-- req: REQ-BASE-001
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()

local function tech(slot, code)
    return GetPlayerTechCount(T.player(slot), T.id(code), true)
end

local function advanceTo(target)
    local now = TimerGetElapsed(FF_gameTimer)
    if target > now then
        T.advance(target - now)
    end
end

local startT = TimerGetElapsed(FF_gameTimer)

-- Before T1 tech delay (startT + 240s): R00D, R00G, R00E all 0; fast/slow spawn triggers disabled.
T.check("before 240s all tier unlock researches are 0 and T1+ spawn loops are disabled", function()
    T.eq(tech(1, "R00D"), 0, "R00D locked before 240s")
    T.eq(tech(1, "R00G"), 0, "R00G locked before 240s")
    T.eq(tech(1, "R00E"), 0, "R00E locked before 240s")
    T.ok(not IsTriggerEnabled(gg_trg_five), "five-second spawn loop disabled before T1")
    T.ok(not IsTriggerEnabled(gg_trg_ten), "ten-second spawn loop disabled before T1")
end)

-- Advance past T1 delay (240s from game start).
advanceTo(startT + 245)
T.check("at 240s T1 unlocks R00D for all active players and enables five/ten spawn loops while T2/T3 remain locked", function()
    for _, slot in ipairs({ 1, 2, 4 }) do
        T.eq(tech(slot, "R00D"), 1, ("R00D unlocked at 240s for seat %d"):format(slot))
        T.eq(tech(slot, "R00G"), 0, ("R00G still locked at 245s for seat %d"):format(slot))
        T.eq(tech(slot, "R00E"), 0, ("R00E still locked at 245s for seat %d"):format(slot))
    end
    T.ok(IsTriggerEnabled(gg_trg_five), "five-second spawn loop enabled at T1")
    T.ok(IsTriggerEnabled(gg_trg_ten), "ten-second spawn loop enabled at T1")
end)

-- Advance past T2 delay (540s from game start).
advanceTo(startT + 545)
T.check("at 540s T2 unlocks R00G for all active players while T3 remains locked", function()
    for _, slot in ipairs({ 1, 2, 4 }) do
        T.eq(tech(slot, "R00G"), 1, ("R00G unlocked at 540s for seat %d"):format(slot))
        T.eq(tech(slot, "R00E"), 0, ("R00E still locked at 545s for seat %d"):format(slot))
    end
end)

-- Advance past T3 delay (720s from game start).
advanceTo(startT + 725)
T.check("at 720s T3 unlocks R00E for all active players", function()
    for _, slot in ipairs({ 1, 2, 4 }) do
        T.eq(tech(slot, "R00E"), 1, ("R00E unlocked at 720s for seat %d"):format(slot))
    end
end)

-- Helper: clear player 1 non-hero, non-structure units so unit cap never blocks spawns.
local function clearTroops(slot)
    for _, u in ipairs(T.unitsOf(slot)) do
        if u.alive and u ~= udg_base[slot] and u ~= udg_herO[slot]
            and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and not IsUnitType(u, UNIT_TYPE_HERO) then
            RemoveUnit(u)
        end
    end
end

local function countType(slot, code)
    local raw = T.id(code)
    local n = 0
    for _, u in ipairs(T.unitsOf(slot)) do
        if u.alive and u.typeId == raw then n = n + 1 end
    end
    return n
end

-- Verify all 5 races across T1..T5 plus a race-switch base spawn their exact expected troop type.
local cases = {
    -- Human T1..T5
    { "Human T1", "h00W", "hrif" },
    { "Human T2", "h00G", "hmil" },
    { "Human T3", "h00V", "hspt" },
    { "Human T4", "h013", "hkni" },
    { "Human T5", "h00O", "h014" },
    -- Orc T1..T5
    { "Orc T1", "h00H", "ohun" },
    { "Orc T2", "h00C", "otbk" },
    { "Orc T3", "h003", "orai" },
    { "Orc T4", "h00M", "otau" },
    { "Orc T5", "h011", "o009" },
    -- Night Elf T1..T5 + switch
    { "Night Elf T1", "h002", "earc" },
    { "Night Elf T2", "h00D", "esen" },
    { "Night Elf T3", "h00J", "e00H" },
    { "Night Elf T3 switch", "h028", "e00H" },
    { "Night Elf T4", "h00L", "e00I" },
    { "Night Elf T5", "h00X", "e004" },
    -- Undead T1..T5
    { "Undead T1", "h00Z", "nskf" },
    { "Undead T2", "h00B", "ucry" },
    { "Undead T3", "h00I", "uskm" },
    { "Undead T4", "h00N", "uabo" },
    { "Undead T5", "h012", "u009" },
    -- Elintian (5th Race) T1..T5
    { "Elintian T1", "u00B", "uban" },
    { "Elintian T2", "n01N", "ngh2" },
    { "Elintian T3", "e00G", "n04X" },
    { "Elintian T4", "h016", "hdhw" },
    { "Elintian T5", "h017", "h018" },
}

T.check("all 5 races T1..T5 and race-switch upgrade cleanly and spawn expected troops", function()
    for _, c in ipairs(cases) do
        local label, baseCode, troopCode = c[1], c[2], c[3]
        clearTroops(1)
        T.upgrade(udg_base[1], baseCode)
        T.eq(GetUnitTypeId(udg_base[1]), T.id(baseCode), label .. ": udg_base[1] updated to " .. baseCode)
        T.advance(9.5) -- longer than the slowest spawn timer (8.75s)
        T.ok(countType(1, troopCode) >= 1, label .. ": spawned " .. troopCode)
    end
end)
