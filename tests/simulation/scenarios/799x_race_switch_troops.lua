-- A troop is the same whether its base was reached by teching or by a race switch: health, armour, attack, range,
-- level and kill gold, with and without upgrades, and after the late-game rise of the kill gold.
local M = require("modes")

-- The troop waves of tiers 1 to 3 start with tier 1, 240 s in.
local TIER_ONE = 245
local UPGRADES = { Rhme = 3, Rhar = 3, Robs = 2, Rhan = 2, R004 = 2 }
-- What the map sets on a spawned unit through natives the simulation does not model.
local given = setmetatable({}, { __mode = "k" })
local function record(native, name)
    local original = _G[native]
    _G[native] = function(unit, value, ...)
        given[unit] = given[unit] or {}
        given[unit][name] = value
        return original(unit, value, ...)
    end
end
record("BlzSetUnitArmor", "armour")
record("BlzSetUnitBaseDamage", "damage")
record("BlzSetUnitDiceNumber", "damage dice")
record("BlzSetUnitDiceSides", "damage dice sides")
local setWeaponField = BlzSetUnitWeaponRealField
function BlzSetUnitWeaponRealField(unit, field, index, value)
    given[unit] = given[unit] or {}
    given[unit][field == UNIT_WEAPON_RF_ATTACK_RANGE and "range" or "attack cooldown"] = value
    return setWeaponField(unit, field, index, value)
end

--- The two base buildings of every troop: { troop, base, switch base }.
local function twins()
    local out = {}
    for switch = 26, 50 do
        local troop = udg_base_troop[switch]
        out[#out + 1] = { troop = troop, base = udg_base_type[troop], switch = udg_base_type[switch] }
    end
    return out
end

--- The first unit slot 1 gets from base building `base`, as { stat = value }.
local function troopFrom(base, code)
    for _, unit in ipairs(T.unitsOf(1, code)) do RemoveUnit(unit) end
    T.upgrade(udg_base[1], T.str(base))
    local unit
    for _ = 1, 40 do
        T.advance(0.25)
        unit = T.unitsOf(1, code)[1]
        if unit then break end
    end
    assert(unit, T.str(base) .. " sends no " .. code)
    local stats = { health = unit.maxLife }
    for name, value in pairs(given[unit]) do stats[name] = value end
    for name, field in pairs({
        ["armour type"] = UNIT_IF_DEFENSE_TYPE,
        level = UNIT_IF_LEVEL,
        ["kill gold"] = UNIT_IF_GOLD_BOUNTY_AWARDED_BASE,
        ["kill gold dice"] = UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE,
        ["kill gold dice sides"] = UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE,
    }) do
        stats[name] = BlzGetUnitIntegerField(unit, field)
    end
    return stats
end

local function checkTwins(when)
    T.check(when .. ": every troop is the same after a race switch", function()
        local pairsOfBases = twins()
        T.eq(#pairsOfBases, 25, "troops with a race-switch base")
        for _, twin in ipairs(pairsOfBases) do
            local code = T.str(udg_spawn_unit[twin.troop])
            local normal, switched = troopFrom(twin.base, code), troopFrom(twin.switch, code)
            for stat, value in pairs(normal) do
                T.eq(switched[stat], value, GetObjectName(udg_spawn_unit[twin.troop]) .. " (" .. code .. ") " .. stat)
            end
        end
    end)
end

M.boot()
M.pick("pub")
M.untilStarted(60)
T.advance(2)
T.pickHeroes()
T.advance(TIER_ONE)

T.check("a Crypt Fiend from a race-switch base keeps its health when it unburrows", function()
    T.upgrade(udg_base[1], "h03J")
    T.advance(9)
    local fiend = T.unitsOf(1, "ucry")[1]
    local health = fiend.maxLife
    T.cast(fiend, "Abur")
    T.eq(fiend.maxLife, health, "health")
end)

checkTwins("no upgrades")
for code, level in pairs(UPGRADES) do SetPlayerTechResearched(T.player(1), T.id(code), level) end
checkTwins("with upgrades")
TriggerExecute(gg_trg_Bounty_Timer_1)
checkTwins("after the kill gold rise")

T.check("the kill gold rise reaches the troops of a race-switch base", function()
    T.eq(troopFrom(T.id("h025"), "orai")["kill gold"], 45, "Raider kill gold")
    T.eq(troopFrom(T.id("h02L"), "e004")["kill gold"], 108, "Dark Dryad kill gold")
end)
