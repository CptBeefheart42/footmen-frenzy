-- One Support hero (category 5) per team, on every way of picking (Single Draft, Public game):
--   - own pick: once a player has the team's Support, a second one bought anyway gives nothing and is explained;
--   - Random Hero never draws a second Support, and when only Supports are left it is refused and keeps the use;
--   - ally pick: a second Support picked for a computer teammate is refused, the picker is not stuck;
--   - a team of computers only never gets a second Support from the core;
--   - debug mode: an extra hero for yourself follows the same limit.
-- Single Draft deals one Support per team pool, so the scenario puts a second one in the pools (as Mirror mode can).
-- Lobby: slots 1, 2 (computer) and 3 are team 1, slots 4 and 5 (computers) team 2, slot 7 team 3.
local M = require("modes")
T.lobby({
    [1] = { name = "PickerOne" },
    [2] = { name = "ComputerTwo", computer = true },
    [3] = { name = "PlayerThree" },
    [4] = { name = "ComputerFour", computer = true },
    [5] = { name = "ComputerFive", computer = true },
    [7] = { name = "EnemySeven" },
})
T.boot()
T.advance(2)
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local function isSupport(id) return HeroPick_KindOf(id) == HeroPick_KIND_SUPPORT end
local function pool(team)
    local out = {}
    for i = 1, HeroPick_PoolSize[team] do out[#out + 1] = HeroPick_PoolHero(team, i) end
    return out
end
local function setPool(team, ids)
    HeroPick_PoolSize[team] = 0
    for _, id in ipairs(ids) do HeroPick_AddToPool(team, id) end
    Tavern_RestockAll()
end
local function poolSupport(team)
    for _, id in ipairs(pool(team)) do if isSupport(id) then return id end end
end
local function otherSupports(but)
    local out = {}
    for i = 1, udg_total_hero_count do
        local id = udg_hero_type[i]
        if HeroPick_InPlay(id) and isSupport(id) and not but[id] then out[#out + 1] = id end
    end
    return out
end

local heroTavern, carryTavern = Tavern_HeroShop[1], Tavern_CarryShop[1]
local first, second2 = poolSupport(1), poolSupport(2)
local spare = otherSupports({ [first] = true, [second2] = true })
local second, third = spare[1], spare[2]
HeroPick_AddToPool(1, second)
Tavern_RestockAll()
T.check("team 1's Hero Tavern offers two Supports", function()
    T.ok(first and second and third and second2, "four Supports in play")
    T.ok(M.stocks(heroTavern, T.str(first)) and M.stocks(heroTavern, T.str(second)), "both on offer")
end)

T.buyUnit(T.unitsOf(1, "eTWP")[1], heroTavern, T.str(first))
T.advance(1)
T.check("slot 1 picks a Support: the Hero Tavern sells no second one", function()
    T.eq(udg_herO[1] and GetUnitTypeId(udg_herO[1]), first, "slot 1 has the Support")
    T.ok(not M.stocks(heroTavern, T.str(second)), "the second Support is off the shelf")
    T.eq(HeroPick_TeamKindCount(1, HeroPick_KIND_SUPPORT), 1, "team 1 has one Support")
end)

local stale = T.buyUnit(T.unitsOf(3, "eTWP")[1], heroTavern, T.str(second))
T.advance(1)
T.check("own pick: a second Support bought anyway gives nothing and is explained", function()
    T.ok(stale and stale.removed, "the sold unit is gone")
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
    T.eq(T.saw(3, "already has its Support hero (1 per team)"), 1, "slot 3 is told why")
    T.ok(T.unitsOf(3, "eTWP")[1] ~= nil, "slot 3 keeps its wisp")
end)

T.check("Random Hero never draws a second Support", function()
    T.ok(not HeroPick_Drawable(1, second), "the second Support is not drawable for team 1")
    T.ok(HeroPick_Drawable(2, second2), "team 2 may still draw its Support")
    local drew = 0
    for _ = 1, 300 do if isSupport(HeroPick_Draw(1)) then drew = drew + 1 end end
    T.eq(drew, 0, "Supports among 300 draws for team 1")
end)

local full = pool(1)
setPool(1, { first, second })
T.buyUnit(T.unitsOf(3, "eTWP")[1], carryTavern, "hTRZ")
T.advance(1)
T.check("Random Hero with only Supports left is refused and keeps the use", function()
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
    T.eq(HeroPick_RandomLeft[1], HeroPick_RANDOM_USES, "no use spent")
    T.eq(T.saw(3, "your team keeps its Random Hero use"), 1, "slot 3 is told why")
end)

setPool(1, full)
T.buyUnit(T.unitsOf(3, "eTWP")[1], carryTavern, "hTRZ")
T.advance(1)
T.check("Random Hero gives a hero that is not a Support", function()
    local hero = udg_herO[3]
    T.ok(hero ~= nil and not isSupport(GetUnitTypeId(hero)), "slot 3 has a hero that is not a Support")
    T.eq(HeroPick_RandomLeft[1], HeroPick_RANDOM_USES - 1, "one use spent")
end)

-- Team 2 (computers only): slot 4 has the team's Support; the pool offers one more Support and one other hero.
local other
for _, id in ipairs(pool(2)) do
    if HeroPick_KindOf(id) == HeroPick_KIND_NONE then other = id; break end
end
setPool(2, { second2, third, other })
HeroPick_Grant(4, second2)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.check("a team of computers gets no second Support at the mass start", function()
    T.eq(udg_herO[4] and GetUnitTypeId(udg_herO[4]), second2, "slot 4 keeps its Support")
    T.eq(udg_herO[5] and GetUnitTypeId(udg_herO[5]), other, "slot 5 gets the hero that is not a Support")
    T.eq(HeroPick_TeamKindCount(2, HeroPick_KIND_SUPPORT), 1, "team 2 has one Support")
end)

local refused = T.buyUnit(T.unitsOf(1, "eTWP")[1], heroTavern, T.str(second))
T.advance(1)
T.check("ally pick: a second Support for the computer teammate is refused, slot 1 is not stuck", function()
    T.ok(HeroPick_NeedsAllyPick(2), "slot 2 needs a hero")
    T.ok(refused and refused.removed, "the sold unit is gone")
    T.eq(udg_herO[2], nil, "slot 2 has no hero")
    T.eq(T.saw(1, "already has its Support hero"), 1, "slot 1 is told why")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 keeps its wisp")
end)

T.check("debug mode: an extra hero for yourself follows the Support limit", function()
    HeroPick_ExtraHeroes = true
    local supportReason = HeroPick_Refusal(3, 3, second)
    HeroPick_ExtraHeroes = false
    T.ok(supportReason:find("already has its Support hero", 1, true), "a second Support: " .. supportReason)
end)
