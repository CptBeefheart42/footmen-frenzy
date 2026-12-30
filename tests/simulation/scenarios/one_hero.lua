-- One hero per player, on both maps.
-- Solo: the map gives every player a food cap of 5 and a hero costs 5, so the game sells nobody a second hero (the
-- engine model refuses it the way the client does), not even while the first one lies dead waiting to be revived;
-- Solo's TP_hero has no other check, so there the food cap is the only guard.
-- 799X: food and the hero limit never stop a tavern click (food cap 10, no hero limit); the picking core refuses a
-- second hero, says why, and the sold unit is gone at once, also while the first hero lies dead. A hero that reaches
-- the tavern area by other means is not made the player's hero. Control: in admin debug mode a second hero is given.
local lobby = T.defaultLobby()
if T.map == "799x" then lobby[1] = { name = "CptBeefheart#21297" } end   -- an admin, for the debug-mode control
T.lobby(lobby)
T.boot()
T.advance(2)

local active = T.map == "799x" and { 1, 2, 4 } or { 1, 5, 8, 12 }
local function heroCount()
    local n = 0
    for _, u in ipairs(T.unitsOf(1)) do if IsUnitType(u, UNIT_TYPE_HERO) and not u.removed then n = n + 1 end end
    return n
end

if T.map == "799x" then
    local M = require("modes")
    M.startPub(true, "SD")
    M.untilStarted(12)
    T.advance(1)
    T.check("every player has food for a second hero and no hero limit", function()
        for _, s in ipairs(active) do
            T.eq(GetPlayerState(T.player(s), PLAYER_STATE_RESOURCE_FOOD_CAP), 10, "food cap of slot " .. s)
            T.eq(GetPlayerTechMaxAllowed(T.player(s), FourCC("HERO")), -1, "hero limit of slot " .. s)
        end
    end)
    local tavern = Tavern_HeroShop[1]
    local heroes = M.heroesIn(tavern)
    T.buyUnit(T.unitsOf(1, "eTWP")[1], tavern, heroes[1])
    T.advance(1)
    local first = udg_herO[1]
    T.check("the first hero is the player's hero", function()
        T.ok(first ~= nil and GetUnitTypeId(first) == FourCC(heroes[1]), "udg_herO[1]")
        T.ok(udg_tp_kill[1], "registered")
    end)
    local buyer = T.unitsOf(2, "eTWP")[1]
    local second = T.buyUnit(first, Tavern_HeroShop[1], heroes[2])
    T.advance(1)
    T.check("a second hero is sold as a click and refused by the core", function()
        T.ok(second ~= nil and second.removed, "the click arrived, the sold unit is gone")
        T.eq(heroCount(), 1, "heroes of slot 1")
        T.eq(udg_herO[1], first, "udg_herO[1] unchanged")
        T.eq(T.saw(1, "you already have a hero"), 1, "slot 1 is told why")
        T.ok(buyer ~= nil, "slot 2 still has its wisp")
    end)
    T.kill(first, T.unit(4, T.footman()))
    T.advance(1)
    T.check("also while the first hero is dead (it can be revived)", function()
        local again = T.buyUnit(first, Tavern_HeroShop[1], heroes[2])
        T.advance(1)
        T.ok(again ~= nil and again.removed, "the sold unit is gone")
        T.eq(heroCount(), 0, "no living hero for slot 1 (the first one lies dead)")
        T.eq(udg_herO[1], first, "udg_herO[1] unchanged")
        T.eq(T.saw(1, "you already have a hero"), 2, "slot 1 is told why")
    end)
    local stray = T.unit(1, heroes[1] == "H00T" and "H005" or "H00T", GetRectCenterX(gg_rct_TAVERN_AREA), GetRectCenterY(gg_rct_TAVERN_AREA))
    T.advance(1)
    T.flush()
    T.check("a hero that reaches the tavern area by other means is not the player's hero", function()
        T.ok(udg_herO[1] == first, "udg_herO[1] unchanged")
        T.ok(stray.removed, "the stray hero is removed")
        T.eq(#T.events("pick"), 1, "pick events (one, the first hero)")
    end)
    T.chat(1, "-debug")
    T.advance(1)
    T.check("control: in admin debug mode a second hero is given", function()
        T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1] or first, Tavern_HeroShop[1] or tavern, heroes[2]) ~= nil, "sold")
        T.advance(1)
        T.eq(#T.unitsOf(1, heroes[2]), 1, "slot 1 has an extra " .. heroes[2])
        T.ok(IsUnitInGroup(T.unitsOf(1, heroes[2])[1], HeroPick_Extras), "kept as an extra hero")
        T.eq(udg_herO[1], first, "the first hero stays udg_herO[1]")
    end)
    return
end

T.advance(18)
-- the player's own tavern (gone once the player has picked: kept from before)
local tavern = T.unitsOf(1, "n02I")[1]
T.check("every player starts with room for exactly one hero", function()
    for _, s in ipairs(active) do
        T.eq(GetPlayerState(T.player(s), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "food cap of slot " .. s)
    end
end)

local first = T.buyUnit(T.unitsOf(1)[1], tavern, "H005")
T.advance(2)
T.check("the first hero is sold and becomes the player's hero", function()
    T.ok(first ~= nil, "first hero sold")
    T.ok(udg_herO[1] == first, "udg_herO[1] is the bought hero")
    T.ok(udg_tp_kill[1], "the tavern's picked flag")
end)

local second = T.buyUnit(first, tavern, "H00T")
local same = T.buyUnit(first, tavern, "H005")
T.advance(2)
T.check("a second hero is never sold (another hero or the same one)", function()
    T.ok(second == nil and same == nil, "second purchase refused")
    T.eq(heroCount(), 1, "heroes of slot 1")
end)

T.kill(first, T.unit(4, T.footman()))
T.advance(1)
T.check("not even while the first hero is dead (it can be revived)", function()
    T.ok(T.buyUnit(T.unitsOf(1)[1], tavern, "H00T") == nil, "purchase with a dead hero refused")
end)
