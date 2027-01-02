-- The list of events of the end screen: what happened in the match, whose team it was, and the words for it.
T.lobby({ [1] = { name = "Alpha#1" }, [3] = { name = "Charlie#3" }, [5] = { name = "Echo#5" }, [6] = { name = "Foxtrot#6" },
    [9] = { name = "India#9" }, [12] = { name = "Lima#12" } })
T.boot(); T.advance(60); T.pickHeroes(); T.advance(60)

local hero, shop = udg_herO, T.shop("n00R")
T.upgrade(udg_base[3], "h013"); T.advance(2)
T.buyItem(hero[3], shop, "I002"); T.advance(2)
UnitAddItemById(hero[6], T.id("I00I")); T.useItem(hero[6], T.items("I00I")[1]); T.advance(2)
SetHeroLevel(hero[9], FF_ML_HERO_MARK, false); T.advance(2)
for _, slot in ipairs({ 5, 6, 9, 12 }) do T.kill(hero[slot], hero[1]); T.advance(2) end
FF_st_tmHits[12] = 1; T.advance(2); FF_st_tmHits[9] = 9; T.advance(2)
TimerStart(udg_KOTH_Setup_Timer, 0.1, false, nil); T.advance(1)
T.kill(udg_KOTH_Hill, hero[6]); T.advance(170)
T.check("the hill goes back to nobody by itself before three minutes are over", function()
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(PLAYER_NEUTRAL_PASSIVE), "its owner")
end)
T.kill(udg_KOTH_Hill, hero[6]); T.advance(100)
T.kill(udg_KOTH_Hill, hero[12]); T.advance(100)
T.kill(udg_KOTH_Hill, hero[6]); T.advance(100)
T.leave(5); T.advance(5)
for _, slot in ipairs({ 6, 9, 12, 5 }) do if FF_UnitAlive(udg_base[slot]) then T.kill(udg_base[slot], hero[1]); T.advance(2) end end
T.advance(10)

local told, teams = {}, {}
for i = 0, FF_EV_events - 1 do
    local text = FF_EP_EventText(i)
    told[text] = (told[text] or 0) + 1
    teams[text] = FF_EV_eventTeam[i]
end
local function tells(text, team)
    T.check(text, function() T.eq(told[text], 1, "times in the list"); T.eq(teams[text], team, "team") end)
end
tells("Charlie: T" .. FF_ML_tier[FF_ML_TroopOfBase(T.id("h013"))] .. " " .. FF_ML_race[FF_ML_TroopOfBase(T.id("h013"))], 1)
tells("Charlie: " .. FF_EP_ItemName(T.id("I002")), 1)
tells("Foxtrot: " .. FF_EP_ItemName(T.id("I00I")), 2)
tells("India: hero level 16", 3)
tells("Alpha: first hero kill", 1)
tells("Alpha: 4 hero kills in a row", 1)
tells("Lima: first transmute", 4)
tells("India: 10th transmute", 3)
tells("Team 2 holds the hill 4 min", 2)
tells("Echo left", 2)
tells("Lima's base died", 4)

T.check("every race has a look for each of its five tiers", function()
    local looks = {}
    for troop = 1, 25 do
        local name = FF_ML_race[troop] .. " " .. FF_ML_tier[troop]
        T.eq(looks[name], nil, name .. " twice"); looks[name] = true
        T.ok(FF_ML_model[troop] ~= "" and FF_ML_modelScale[troop] > 0, name .. " has a model")
    end
    for _, race in ipairs({ "Human", "Orc", "Undead", "Night Elf", "Elintian" }) do
        for tier = 1, 5 do T.ok(looks[race .. " " .. tier], race .. " " .. tier) end
    end
end)
