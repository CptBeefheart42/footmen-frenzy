-- Ally hero pick (799X, shared team taverns, Private game). Nothing is armed: whom a purchase is for follows from the
-- situation at the moment of buying.
--   - A player without a hero who buys picks for themselves.
--   - Before the mass a player with a hero who buys is refused ("you already have a hero").
--   - From the mass start a player with a hero who buys picks for a teammate who needs a hero (still in the game:
--     away from the keyboard or a computer). A player who leaves without a hero can be picked for by a teammate
--     immediately, without waiting for the mass, as long as their base is alive. With two such teammates a dialog asks
--     which, with Cancel; Cancel leaves everything as it was.
--   - Selecting the tavern tells such a player whom their purchase is for.
--   - No forced random fallback for anyone; once a leaver's base is destroyed they can no longer be picked for.
--   - The usual rules hold (one hero per player, one carry per team, no Random Hero in Private, no bonus items), and
--     nobody's food changes.
-- Lobby: team 1 = slots 1 (picker), 2 and 3 (away); team 2 = slots 4 (leaves), 5 (picker) and 6 (leaves, unpicked).
local M = require("modes")
T.lobby({
    [1] = { name = "AllyPickOne" },
    [2] = { name = "AfkTwo" },
    [3] = { name = "AfkThree" },
    [4] = { name = "LeaverFour" },
    [5] = { name = "EnemyFive" },
    [6] = { name = "LeaverSix" },
})
T.boot()
T.advance(2)
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)

local function isCarry(code) return HeroPick_IsCarry(FourCC(code)) end
local function food(slot) return GetPlayerState(T.player(slot), PLAYER_STATE_RESOURCE_FOOD_CAP) end
local function itemsOf(hero)
    local out = {}
    for s = 0, 5 do
        local it = UnitItemInSlot(hero, s)
        if it then out[#out + 1] = GetItemTypeId(it) end
    end
    table.sort(out)
    return table.concat(out, ",")
end
local heroTavern, carryTavern = Tavern_HeroShop[1], Tavern_CarryShop[1]
local function wisp(slot) return T.unitsOf(slot, "eTWP")[1] end

local carry = M.heroesIn(carryTavern)[1]
T.check("Single Draft: Hero Tavern sells categories 1-11, Carry Tavern the carries; no Random Hero in Private", function()
    T.ok(carry ~= nil, "the Carry Tavern has carries")
    for _, h in ipairs(M.heroesIn(heroTavern)) do T.ok(not isCarry(h), "no carry in the Hero Tavern: " .. h) end
    for _, h in ipairs(M.heroesIn(carryTavern)) do T.ok(isCarry(h), "only carries in the Carry Tavern: " .. h) end
    T.ok(not M.stocks(carryTavern, "hTRZ"), "no Random Hero in a Private game")
end)
T.ok(T.buyUnit(wisp(1), carryTavern, carry), "slot 1 picks " .. tostring(carry))
T.advance(2)
T.check("slot 1 has the team's carry; no carry left for sale", function()
    T.eq(GetUnitTypeId(udg_herO[1]), FourCC(carry), "slot 1's hero")
    for _, h in ipairs(M.heroesIn(carryTavern)) do T.ok(not isCarry(h), "no carry left for sale: " .. h) end
end)

T.check("before the mass: a player with a hero who buys is refused", function()
    T.eq(wisp(1), nil, "slot 1 has no wisp")
    local sold = T.buyUnit(udg_herO[1], heroTavern, M.heroesIn(heroTavern)[1])
    T.advance(0.5)
    T.ok(sold and sold.removed, "the sold unit is gone")
    T.eq(udg_herO[2], nil, "slot 2 got nothing")
    T.eq(udg_herO[3], nil, "slot 3 got nothing")
    T.eq(T.saw(1, "you already have a hero"), 1, "slot 1 is told why")
end)

T.ok(T.buyUnit(wisp(5), Tavern_HeroShop[2], M.heroesIn(Tavern_HeroShop[2])[1]), "slot 5 picks")
T.advance(0.5)
local hero5 = GetUnitTypeId(udg_herO[5])
T.leave(4)
T.advance(0.5)

T.check("before the mass: a leaver without a hero can be picked for immediately", function()
    T.eq(HeroPick_AllyPickOpen, false, "mass ally-pick is not open yet")
    T.eq(HeroPick_NeedsAllyPick(4), true, "leaver slot 4 needs a hero immediately")
    T.eq(HeroPick_NeedsAllyPick(6), false, "still-playing slot 6 cannot be picked for before mass")
    T.ok(Tavern_HeroShop[2] ~= nil, "team 2's tavern stays open for slot 5")
    T.ok(wisp(5) ~= nil, "slot 5 gets a wisp to pick for leaver slot 4")
    local forFour = M.heroesIn(Tavern_HeroShop[2])[1]
    T.ok(T.buyUnit(wisp(5), Tavern_HeroShop[2], forFour) ~= nil, "slot 5 buys " .. tostring(forFour) .. " for slot 4")
    T.advance(1)
    T.ok(udg_herO[4] ~= nil and GetUnitTypeId(udg_herO[4]) == FourCC(forFour), "leaver slot 4 received the hero")
    T.eq(GetOwningPlayer(udg_herO[4]), T.player(4), "owned by slot 4")
    T.eq(GetUnitTypeId(udg_herO[5]), hero5, "slot 5 kept its own hero")
    T.eq(wisp(5), nil, "slot 5's wisp is gone after picking for slot 4")
end)

T.leave(6)
T.advance(1)

local foodBefore = { food(1), food(2), food(3) }
local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)
T.check("at the mass start the ally pick opens; nobody is given a random hero", function()
    T.eq(HeroPick_AllyPickOpen, true, "ally pick open")
    T.ok(HeroPick_NeedsAllyPick(2) and HeroPick_NeedsAllyPick(3), "slots 2 and 3 need a hero")
    T.eq(udg_herO[2], nil, "no forced hero for slot 2")
    T.eq(udg_herO[3], nil, "no forced hero for slot 3")
    T.ok(wisp(1) ~= nil, "slot 1 gets a wisp to buy for them")
end)

T.select(1, heroTavern)
T.advance(0.1)
T.check("selecting the tavern tells slot 1 whom a purchase is for", function()
    T.eq(T.saw(1, "your purchase picks a hero for AfkTwo or AfkThree"), 1, "told")
    T.eq(#T.buttons(1), 0, "no dialog, nothing armed")
end)

local forTwo = M.heroesIn(heroTavern)[1]
T.buyUnit(wisp(1), heroTavern, forTwo)
T.advance(0.5)
T.check("two teammates need a hero: a dialog asks which, with Cancel", function()
    T.eq(#T.buttons(1), 3, "two teammates + Cancel")
    T.eq(udg_herO[2], nil, "no hero yet")
end)
T.click(1, "Cancel")
T.advance(0.5)
T.check("Cancel leaves everything as it was", function()
    T.eq(udg_herO[2], nil, "slot 2 has no hero")
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
    T.ok(M.stocks(heroTavern, forTwo), forTwo .. " still for sale")
end)

T.buyUnit(wisp(1), heroTavern, forTwo, { dx = 300 })
T.advance(0.5)
T.click(1, "AfkTwo")
T.advance(1)
T.check("choosing AfkTwo gives them the hero; slot 1 keeps its own", function()
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(forTwo), "slot 2 has the hero")
    T.eq(GetOwningPlayer(udg_herO[2]), T.player(2), "owned by slot 2")
    T.eq(GetUnitTypeId(udg_herO[1]), FourCC(carry), "slot 1 keeps its own hero")
    T.eq(T.saw(1, "chose " .. GetObjectName(FourCC(forTwo)) .. " for AfkTwo"), 1, "the team is told")
    T.eq(food(1), foodBefore[1], "slot 1's food cap unchanged")
    T.eq(food(2), foodBefore[2], "slot 2's food cap unchanged")
end)

T.buyUnit(wisp(1), carryTavern, "hTRZ")
T.advance(0.5)
T.check("Random Hero bought anyway in a Private game: refused", function()
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
    T.eq(T.saw(1, "Random Hero is only part of Public games"), 1, "slot 1 is told why")
end)

T.buyUnit(wisp(1), heroTavern, M.heroesIn(heroTavern)[1], { late = true })
T.advance(1)
T.check("one teammate left in need: the purchase is theirs, no dialog, usual items, no food change", function()
    T.eq(#T.buttons(1), 0, "no dialog")
    T.ok(udg_herO[3] ~= nil, "slot 3 has a hero")
    T.ok(not HeroPick_IsCarry(GetUnitTypeId(udg_herO[3])), "no second carry for team 1")
    T.eq(itemsOf(udg_herO[3]), itemsOf(udg_herO[2]), "the same starting items")
    T.ok(not itemsOf(udg_herO[3]):find(tostring(FourCC("bspd")), 1, true), "no Boots of Speed")
    T.eq(food(3), foodBefore[3], "slot 3's food cap unchanged")
    T.eq(food(1), foodBefore[1], "slot 1's food cap unchanged")
    T.eq(wisp(1), nil, "nobody left to pick for: slot 1's wisp is gone")
end)

T.check("an unpicked leaver stays pickable until their base dies, with no forced random fallback", function()
    T.eq(HeroPick_NeedsAllyPick(6), true, "leaver slot 6 is pickable while base is alive")
    T.ok(Tavern_HeroShop[2] ~= nil, "team 2's taverns stay open for leaver slot 6")
end)

T.advance(60)
T.check("no forced random fallback well past 120 s", function()
    T.eq(udg_herO[6], nil, "slot 6 still has no forced random hero")
    T.kill(udg_base[6], udg_herO[1])
    T.advance(1)
    T.eq(HeroPick_NeedsAllyPick(6), false, "leaver slot 6 cannot be picked for once its base is gone")
    T.eq(wisp(5), nil, "slot 5's wisp is gone once no ally needs a hero")
    T.ok(Tavern_HeroShop[2] ~= nil and Tavern_CarryShop[2] ~= nil, "team 2's taverns stay on the map for observers")
end)
