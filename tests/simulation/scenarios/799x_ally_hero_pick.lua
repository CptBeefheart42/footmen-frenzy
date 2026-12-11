-- Mass-start ally hero pick (799X, shared team taverns): replaces the old 120 s forced random auto-hero.
--   - Before mass: a leaver without a hero has no wisp; selecting a tavern does not open the ally pick.
--   - At mass start: unpicked slots with a living base and an active human teammate (AFK players and leavers) can
--     get a hero from a teammate: the teammate selects a tavern (or types -pick), chooses the ally when two need
--     one, and buys the hero in the same Hero / Carry Tavern as their own, without paging. Random Hero works too.
--   - The usual rules hold: one hero per player, 5 food, one carry per team, no bonus items.
--   - No random fallback: if nobody picks for an unpicked slot, it stays without a hero.
--   - Destroying a leaver's base ends their eligibility and closes the taverns once nobody needs them.
local M = require("modes")
local lobby = {
    [1] = { name = "AllyPickOne" },
    [2] = { name = "LeaverTwo" },
    [3] = { name = "AfkThree" },
    [4] = { name = "EnemyFour" },
    [5] = { name = "EnemyFive" },
}
T.lobby(lobby)
T.boot()
T.advance(2)
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)

local function isCarry(code)
    local idx = FFR_Index(FourCC(code))
    return idx > 0 and udg_hero_category[idx] >= 12
end

-- Slot 1 picks a carry in the Carry Tavern: the team's one carry.
local carry = M.heroesIn(DraftCarry[1])[1]
T.check("Single Draft: Hero Tavern sells categories 1-11, Carry Tavern the carries and Random Hero", function()
    T.ok(carry ~= nil, "the Carry Tavern has carries")
    for _, h in ipairs(M.heroesIn(DraftShop[1])) do T.ok(not isCarry(h), "no carry in the Hero Tavern: " .. h) end
    for _, h in ipairs(M.heroesIn(DraftCarry[1])) do T.ok(isCarry(h), "only carries in the Carry Tavern: " .. h) end
    T.ok(M.stocks(DraftCarry[1], "hTRZ"), "Random Hero in the Carry Tavern")
end)
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], DraftCarry[1], carry), "slot 1 picks " .. tostring(carry))
T.advance(2)
T.check("a carry pick locks team 1's Carry Tavern", function()
    T.eq(CarryTav_locked[1], true, "team 1 carry locked")
    for _, h in ipairs(M.heroesIn(DraftCarry[1])) do T.ok(not isCarry(h), "no carry left for sale: " .. h) end
end)

-- Slot 2 leaves before mass without picking a hero (base survives because slot 1 & 3 are still active).
T.leave(2)
T.advance(2)
T.select(1, DraftShop[1])
T.chat(1, "-pick")
T.advance(1)
T.check("before mass: leaver slot 2 has no wisp, ally pick is closed", function()
    T.eq(FF_AutoPick_allyOpen, false, "ally pick closed before mass")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "no wisp for the leaver before mass")
    T.eq(#T.buttons(1), 0, "no ally chooser before mass")
    T.ok(not DraftPicking[1], "slot 1 is not picking")
end)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.check("at mass start: the ally pick opens without forcing random heroes", function()
    T.eq(FF_AutoPick_allyOpen, true, "ally pick open")
    T.eq(udg_herO[2], nil, "no forced hero for leaver slot 2")
    T.eq(udg_herO[3], nil, "no forced hero for AFK slot 3")
end)

-- Slot 1 selects the Hero Tavern: two allies need a hero, so the ally chooser opens; then slot 1 buys for slot 2.
T.select(1, DraftShop[1])
T.advance(0.1)
T.check("two unpicked allies: the ally chooser opens", function()
    T.eq(#T.buttons(1), 3, "two allies + Cancel")
end)
T.click(1, "LeaverTwo")
T.advance(0.5)
T.check("choosing LeaverTwo lets slot 1 buy in the taverns for them", function()
    T.ok(DraftPicking[1], "slot 1 is picking")
    T.eq(FF_AP_target[1], 2, "for slot 2")
    T.eq(GetPlayerState(T.player(1), PLAYER_STATE_RESOURCE_FOOD_CAP), 10, "room for one more hero while picking")
    T.ok(T.unitsOf(1, "eTWP")[1] ~= nil, "slot 1 has a wisp at the taverns")
end)
local forTwo = M.heroesIn(DraftShop[1])[1]
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], DraftShop[1], forTwo) ~= nil, "slot 1 buys " .. tostring(forTwo))
T.advance(1)
T.check("the bought hero is slot 2's, and slot 1 is back to one hero", function()
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(forTwo), "slot 2 has the hero")
    T.eq(GetOwningPlayer(udg_herO[1]), T.player(1), "slot 1 keeps its own hero")
    T.ok(not DraftPicking[1], "the pick ended")
    T.eq(GetPlayerState(T.player(1), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "slot 1 food cap back to 5")
    T.eq(GetPlayerState(T.player(2), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "slot 2 food cap 5")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "slot 2 wisp removed")
    T.eq(T.buyUnit(udg_herO[1], DraftShop[1], M.heroesIn(DraftShop[1])[1]), nil, "slot 1 cannot buy a second hero")
end)

-- One ally left: -pick starts the pick for slot 3 at once; Random Hero in the Carry Tavern serves them.
local randomLeft = T66_RandomLeft[1]
T.chat(1, "-pick")
T.advance(0.5)
T.check("-pick with one unpicked ally picks for them directly", function()
    T.eq(#T.buttons(1), 0, "no chooser")
    T.eq(FF_AP_target[1], 3, "for slot 3")
end)
local function itemsOf(hero)
    local out = {}
    for s = 0, 5 do
        local it = UnitItemInSlot(hero, s)
        if it then out[#out + 1] = GetItemTypeId(it) end
    end
    table.sort(out)
    return table.concat(out, ",")
end
T.buyUnit(T.unitsOf(1, "eTWP")[1], DraftCarry[1], "hTRZ")
T.advance(1)
T.check("Random Hero for an ally: one hero like any other, no carry after the team's carry, no bonus items", function()
    T.ok(udg_herO[3] ~= nil, "slot 3 has a hero")
    T.ok(udg_hero_category[FFR_Index(GetUnitTypeId(udg_herO[3]))] < 12, "no second carry for team 1")
    T.eq(T66_RandomLeft[1], randomLeft - 1, "one team Random use spent")
    T.eq(itemsOf(udg_herO[3]), itemsOf(udg_herO[2]), "the same starting items as a bought hero")
    T.ok(not itemsOf(udg_herO[3]):find(tostring(FourCC("bspd")), 1, true), "no Boots of Speed")
    T.eq(GetPlayerState(T.player(3), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "slot 3: room for this one hero only")
    T.ok(not DraftPicking[1], "the pick ended")
end)

-- Team 2 (before the AFK kick): slot 5 picks its own hero, slot 4 leaves without one; destroying slot 4's base
-- ends its eligibility.
T.ok(T.buyUnit(T.unitsOf(5, "eTWP")[1], DraftShop[2], M.heroesIn(DraftShop[2])[1]), "slot 5 picks")
T.leave(4)
T.advance(2)
T.ok(DraftShop[2] ~= nil, "team 2 taverns stay open for the leaver")
udg_base[4] = nil
T.advance(1)
T.check("destroying a leaver's base closes the ally pick and the taverns", function()
    T.eq(FF_AutoPick_AllyEligible(4), false, "slot 4 no longer eligible without base")
    T.eq(T.unitsOf(4, "eTWP")[1], nil, "slot 4 wisp removed")
    T.eq(DraftShop[2], nil, "team 2 Hero Tavern closed")
    T.eq(DraftCarry[2], nil, "team 2 Carry Tavern closed")
end)

T.advance(60)
T.check("no forced random fallback well past 120 s", function()
    T.eq(udg_herO[4], nil, "slot 4 still has no hero")
end)
