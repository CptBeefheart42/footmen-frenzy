-- The picking core's team rules through Single Draft's taverns (Public game), and the ally pick for a computer
-- teammate:
--   - one Carry hero per team: once a player has one, the Carry Tavern sells no carry, and a carry bought anyway
--     (a stock not yet refreshed) gives nothing, is explained, and leaves the buyer free to pick another hero;
--   - one Transmute hero per team: a second one is refused by the core whatever offers it;
--   - after the mass start a player with a hero picks for a teammate without one (here a computer): the hero is the
--     teammate's, at the teammate's base with the usual items, and the picker carries on normally; a second carry for
--     the team is refused there too, and the picker is not left stuck;
--   - nobody's food or hero limit changes for an ally pick.
--   - a team of computers only gets its heroes from the core at the mass start (nobody could pick for it).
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

local function near(a, b) return math.abs(a - b) < 1 end
local function atBase(slot, u)
    local start = GetPlayerStartLocation(T.player(slot))
    return near(GetUnitX(u), GetStartLocationX(start)) and near(GetUnitY(u), GetStartLocationY(start))
end
local function itemCount(u)
    local n = 0
    for s = 0, 5 do if UnitItemInSlot(u, s) then n = n + 1 end end
    return n
end
local function carries(team)
    local out = {}
    for _, code in ipairs(M.heroesIn(Tavern_CarryShop[team])) do
        if HeroPick_IsCarry(FourCC(code)) then out[#out + 1] = code end
    end
    return out
end

local carryTavern, heroTavern = Tavern_CarryShop[1], Tavern_HeroShop[1]
local firstCarry, secondCarry = carries(1)[1], carries(1)[2]
T.check("Single Draft: the Carry Tavern sells the team's carries and Random Hero, the Hero Tavern the rest", function()
    T.ok(firstCarry and secondCarry, "two carries on offer")
    for _, h in ipairs(M.heroesIn(heroTavern)) do T.ok(not HeroPick_IsCarry(FourCC(h)), "no carry in the Hero Tavern: " .. h) end
    T.ok(M.stocks(carryTavern, "hTRZ"), "Random Hero in the Carry Tavern")
end)

T.buyUnit(T.unitsOf(1, "eTWP")[1], carryTavern, firstCarry)
T.advance(1)
T.check("slot 1 picks the team's carry: the Carry Tavern sells no more carries", function()
    T.ok(udg_herO[1] and GetUnitTypeId(udg_herO[1]) == FourCC(firstCarry), "slot 1 has " .. firstCarry)
    T.eq(#carries(1), 0, "no carry left on offer")
    T.ok(M.stocks(carryTavern, "hTRZ"), "Random Hero still on offer")
end)

local stale = T.buyUnit(T.unitsOf(3, "eTWP")[1], carryTavern, secondCarry)
T.advance(1)
T.check("a second carry bought anyway gives nothing and is explained", function()
    T.ok(stale and stale.removed, "the sold unit is gone")
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
    T.eq(T.saw(3, "already has its Carry hero"), 1, "slot 3 is told why")
    T.ok(T.unitsOf(3, "eTWP")[1] ~= nil, "slot 3 keeps its wisp")
end)

T.check("one Transmute hero per team, whichever pool offers it", function()
    local transmutes = {}
    for i = 1, udg_total_hero_count do
        local id = udg_hero_type[i]
        if HeroPick_InPlay(id) and HeroPick_KindOf(id) == HeroPick_KIND_TRANSMUTE then transmutes[#transmutes + 1] = id end
    end
    T.ok(#transmutes >= 2, "two transmutes in play")
    HeroPick_AddToPool(1, transmutes[1])
    HeroPick_AddToPool(1, transmutes[2])
    T.eq(HeroPick_Try(3, 3, transmutes[1]), "", "slot 3 picks a transmute")
    T.ok(HeroPick_Refusal(3, 3, transmutes[2]):find("you already have a hero", 1, true), "slot 3 has its hero")
    local reason = HeroPick_HeroRefusal(1, transmutes[2])
    T.ok(reason:find("already has its Transmute hero", 1, true), "a second transmute: " .. reason)
end)

-- Mass start: computer slot 2 has no hero, slot 1 picks for them; team 2 (computers only) gets its heroes.
local foodBefore = { GetPlayerState(T.player(1), PLAYER_STATE_RESOURCE_FOOD_CAP), GetPlayerState(T.player(2), PLAYER_STATE_RESOURCE_FOOD_CAP) }
local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.check("at the mass start the computer teammate may get a hero from slot 1", function()
    T.ok(HeroPick_AllyPickOpen, "ally pick open")
    T.ok(HeroPick_NeedsAllyPick(2), "slot 2 (computer) needs a hero")
    T.eq(udg_herO[2], nil, "slot 2 is not given a random hero: it has human teammates")
    T.eq(HeroPick_PlayerRefusal(7, 2), "you can pick only for a teammate.", "an enemy may not pick for slot 2")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 has a wisp at the taverns")
end)
T.check("a team of computers only gets its heroes from the core at the mass start", function()
    for _, slot in ipairs({ 4, 5 }) do
        local hero = udg_herO[slot]
        T.ok(hero ~= nil and udg_tp_kill[slot], "slot " .. slot .. " has a registered hero")
        T.ok(hero and HeroPick_PoolSlot(2, GetUnitTypeId(hero)) > 0, "from team 2's pool")
    end
    T.ok(GetUnitTypeId(udg_herO[4]) ~= GetUnitTypeId(udg_herO[5]), "two different heroes")
    T.ok(HeroPick_TeamKindCount(2, HeroPick_KIND_CARRY) <= 1, "at most one carry")
    T.eq(HeroPick_RandomLeft[2], 3, "no Random Hero use spent")
end)

local refused = T.buyUnit(T.unitsOf(1, "eTWP")[1], carryTavern, secondCarry, { dx = 300 })
T.advance(1)
T.check("a second carry for the computer is refused, and slot 1 is not stuck", function()
    T.ok(refused and refused.removed, "the sold unit is gone")
    T.eq(udg_herO[2], nil, "slot 2 has no hero")
    T.eq(T.saw(1, "already has its Carry hero"), 1, "slot 1 is told why")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 keeps its wisp")
end)

local pick = M.heroesIn(heroTavern)[1]
T.buyUnit(T.unitsOf(1, "eTWP")[1], heroTavern, pick, { late = true, dx = 300 })
T.advance(1)
T.check("the hero slot 1 buys is the computer's, at its base, with its items", function()
    local hero = udg_herO[2]
    T.ok(hero ~= nil and GetUnitTypeId(hero) == FourCC(pick), "slot 2 has " .. pick)
    T.eq(hero and GetOwningPlayer(hero), T.player(2), "owned by slot 2")
    T.ok(hero and atBase(2, hero), "at slot 2's base")
    T.ok(hero and itemCount(hero) >= 4, "with its starting items")
    T.eq(#T.unitsOf(1, pick), 0, "slot 1 got no second hero")
    T.eq(T.saw(1, "chose " .. GetObjectName(FourCC(pick)) .. " for ComputerTwo"), 1, "the team is told")
end)
T.check("slot 1 carries on normally, nobody's food changed", function()
    T.eq(GetPlayerState(T.player(1), PLAYER_STATE_RESOURCE_FOOD_CAP), foodBefore[1], "slot 1's food cap unchanged")
    T.eq(GetPlayerState(T.player(2), PLAYER_STATE_RESOURCE_FOOD_CAP), foodBefore[2], "slot 2's food cap unchanged")
    T.eq(T.unitsOf(1, "eTWP")[1], nil, "slot 1's wisp is gone: nobody left to pick for")
    T.eq(GetUnitTypeId(udg_herO[1]), FourCC(firstCarry), "slot 1 keeps its own hero")
    T.ok(Tavern_HeroShop[1] ~= nil and Tavern_CarryShop[1] ~= nil, "team 1's taverns stay on the map for observers")
    T.ok(#M.heroesIn(Tavern_CarryShop[1]) > 0, "unpicked carries are back in team 1's Carry Tavern for observers")
    T.ok(not M.sells(Tavern_CarryShop[1], firstCarry), "picked carry stays out of stock")
    T.ok(not M.sells(Tavern_HeroShop[1], pick), "picked hero stays out of stock")
    T.ok(not M.stocks(Tavern_CarryShop[1], "hTRZ"), "Random Hero is gone once the team has finished picking")
end)

local unpickedCarry = M.heroesIn(Tavern_CarryShop[1])[1]
local extra = T.buyUnit(udg_herO[1], Tavern_CarryShop[1], unpickedCarry)
T.advance(1)
T.check("kept taverns cannot sell another hero once the team has finished picking", function()
    T.ok(extra ~= nil and extra.removed, "the sale click is removed immediately")
    T.eq(#T.unitsOf(1, unpickedCarry), 0, "slot 1 got no second hero from the kept Carry Tavern")
    T.eq(GetUnitTypeId(udg_herO[1]), FourCC(firstCarry), "slot 1 keeps its original hero")
    T.ok(T.saw(1, "you already have a hero") >= 1, "slot 1 is told it already has a hero")
end)
