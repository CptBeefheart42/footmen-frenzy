-- Places, medals, awards and the list of events, with numbers made up here: equal numbers, players who went out early,
-- a whole team with the same hill gold, and a match with more events than the list has room for.
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)
T.chat(1, "-debug"); T.advance(0.5)
T.chat(1, "-endscreen 1"); T.advance(10)

local function put(key, numbers) for slot = 1, 12 do FF_EV_stat[slot * 16 + key] = numbers[slot] or 0 end end
local function medals(key) local all = ""; for slot = 1, 12 do all = all .. FF_EP_Medal(slot, key) end; return all end

put(FF_ML_KILLS, { 50, 90, 90, 70, 60 })
T.check("equal numbers share a medal, and the next place is skipped", function() T.eq(medals(FF_ML_KILLS), "011300000000", "medals") end)
put(FF_ML_HKILLS, { 5, 12, 3, 12, 12 }); put(FF_ML_HLOST, { 4, 9, 4, 2, 2, 8, 8, 8, 8, 8, 8, 8 })
T.check("of equals the award goes to who lost fewer heroes", function() T.eq(FF_EP_BestAt(FF_ML_HKILLS), 4, "hero kills") end)
T.check("nobody gets an award for nothing", function() put(FF_ML_TRANSMUTES, {}); T.eq(FF_EP_BestAt(FF_ML_TRANSMUTES), 0, "transmutes") end)

put(FF_ML_LOST, { 300, 310, 320, 200, 210, 220, 20, 30, 40, 10, 11, 12 })
for slot = 1, 12 do FF_EV_outAt[slot] = 0 end
for slot = 4, 6 do FF_EV_outAt[slot] = FF_EV_length - 5 end
for slot = 7, 12 do FF_EV_outAt[slot] = FF_EV_length // 2 + 60 end
T.check("few losses count for those who were there until the end, the last beaten team too", function()
    for slot = 7, 12 do T.eq(FF_EP_Medal(slot, FF_ML_LOST), 0, "slot " .. slot .. " went out early") end
    T.eq(FF_EP_BestAt(FF_ML_LOST), 4, "the fewest")
end)
T.check("the made-up match pays the hill to whole teams, as the map does, and the award names the team", function()
    FF_EV_SamplePlayers()
    for team = 0, 3 do for i = 2, 3 do T.eq(FF_EV_Stat(team * 3 + i, FF_ML_HILL), FF_EV_Stat(team * 3 + 1, FF_ML_HILL), "team " .. team + 1) end end
    local found = 0
    for _, f in ipairs(T.frames()) do if f.parent == FF_EP_page[5] and f.text:find("Team 1", 1, true) then found = found + 1 end end
    T.eq(found, 1, "cards with a team's name")
end)

FF_EV_events = 0
for i = 1, 30 do FF_EV_AddEvent(i, FF_ML_SPREED, 1, 1, 0, 3); FF_EV_AddEvent(i, FF_ML_KOTH, 0, 1, 0, 3) end
for i = 1, 10 do FF_EV_AddEvent(40 + i, FF_ML_KEYITEM, 1, 1, T.id("I003"), 0) end
for slot = 4, 12 do FF_EV_AddEvent(60 + slot, FF_ML_FELL, slot, (slot - 1) // 3 + 1, T.id("hbar"), 0) end
FF_EV_AddEvent(100, FF_ML_END, 1, 1, 0, 0)
local before = #T.frames()
for column = 0, 3 do FF_EP_MakeList(column) end
T.check("a list that is too long drops hill holds first; every fallen base and the end are on it", function()
    local text = ""
    for i, f in ipairs(T.frames()) do if i > before then text = text .. f.text .. "\n" end end
    T.ok(text:find("final strike", 1, true), "the end")
    local _, fallen = text:gsub("base", "")
    T.eq(fallen, 9, "fallen bases")
end)
T.check("a full log still takes the end of the match", function()
    FF_ML_events = FF_ML_EVENTS
    T.eq(FF_ML_Event(FF_ML_SPREED, 1, 1, 0, 3), FF_ML_EVENTS, "no room for a spree"); T.eq(FF_ML_events, FF_ML_EVENTS, "events")
    FF_ML_Event(FF_ML_END, 1, 1, 0, 0); T.eq(FF_ML_events, FF_ML_EVENTS + 1, "events with the end")
end)
T.check("events stand in the order of time, whatever order they come in", function()
    FF_EV_events = 0
    FF_EV_AddEvent(30, FF_ML_LEFT, 1, 1, 0, 0); FF_EV_AddEvent(10, FF_ML_KOTH, 0, 2, 0, 4); FF_EV_AddEvent(20, FF_ML_LEVELED, 4, 2, 0, 16)
    local all = {}
    for i = 0, 2 do all[i + 1] = FF_EV_eventAt[i] .. " " .. FF_EP_EventText(i):gsub("^" .. FF_EV_name[4], "P4"):gsub("^" .. FF_EV_name[1], "P1") end
    T.eq(table.concat(all, ", "), "10 Team 2 holds the hill 4 min, 20 P4: hero level 16, 30 P1 left", "the list")
end)
