-- The end screen (projects/799x/addons/49e-endshow.j) after a won game: everybody turns their own pages, nothing
-- turns by itself, and it stays until a player leaves. Only the league's bot gets the map's own end window.
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [4] = { name = "Delta#4444" },
    [7] = { name = "Golf#7777" }, [14] = { name = "Watcher#1414", observer = true, team = 4 }, [13] = { name = "MangoThief#115445", observer = true, team = 4 } })
T.boot()
T.advance(60)
T.pickHeroes()
T.advance(60)

-- Slot 1 upgrades the base and slot 2 sends gold. Slot 7 loses the hero and the base first, slot 4 at the end.
local foot = T.unitsOf(1, T.footman())[1]
T.upgrade(udg_base[1], "h013")
UnitAddItemById(udg_herO[4], T.id("I003"))
local carried = {}
for place = 0, 5 do
    local item = UnitItemInSlot(udg_herO[4], place)
    carried[place] = item and GetObjectName(GetItemTypeId(item)) or ""
end
T.tribute(2, 1, 400)
T.kill(udg_herO[7], foot)
T.advance(2)
T.kill(udg_base[7], foot)
T.advance(120)
T.kill(udg_herO[4], udg_herO[2])
T.kill(udg_base[4], foot)
T.advance(3)

T.check("the numbers are those of the game", function()
    T.eq(FF_EV_winner, "Team 1", "winner")
    T.eq(FF_EV_players, 4, "players")
    T.eq(FF_EV_teams, 3, "teams")
    T.eq(FF_EV_team[0] .. FF_EV_team[1] .. FF_EV_team[2], "123", "teams by place")
    T.eq(FF_EV_Stat(1, FF_ML_HKILLS), 1, "hero kills of slot 1")
    T.eq(FF_EV_Stat(2, FF_ML_HKILLS), 1, "hero kills of slot 2")
    T.eq(FF_EV_Stat(4, FF_ML_HLOST), 1, "heroes lost by slot 4")
    T.eq(FF_EV_Stat(2, FF_ML_NET), 400, "gold slot 2 gave")
    T.eq(FF_EV_Stat(1, FF_ML_NET), -400, "gold slot 1 got")
    T.eq(FF_EV_Stat(1, FF_ML_TECH), 4000, "gold slot 1 put into the base")
    T.ok(FF_EV_outAt[7] > 0 and FF_EV_outAt[7] < FF_EV_outAt[4], "slot 7 was out before slot 4")
end)
T.check("they are those of the result file, too", function()
    local same = { ukills = FF_ML_KILLS, hkills = FF_ML_HKILLS, koth_gold = FF_ML_HILL, deny_own = FF_ML_DENIED, tm_hits = FF_ML_TRANSMUTES,
                   razed = FF_ML_RAZED, hero_lvl = FF_ML_LEVEL }
    for _, slot in ipairs({ 1, 2, 4, 7 }) do
        for column, key in pairs(same) do T.eq(FF_EV_Stat(slot, key), tonumber(T.stats(slot)[column] or 0), column .. " of slot " .. slot) end
    end
end)
T.check("what happened in the last seconds is in the picture", function()
    T.eq(FF_ML_sampleAt[FF_ML_samples - 1], FF_ML_length, "the last sample is the end")
end)
T.check("the shares of everybody who still plays add up to one at every point", function()
    for point = 0, FF_EV_points - 1 do
        local sum = 0
        for slot = 1, 12 do sum = sum + FF_EV_share[point * 13 + slot] end
        T.ok(math.abs(sum - 1) < 0.001, "point " .. point)
        T.ok(point == 0 or FF_EV_pointAt[point] >= FF_EV_pointAt[point - 1], "in the order of time")
    end
    T.eq(FF_EV_pointAt[FF_EV_points - 1], FF_EV_length, "the last point is the end")
end)
T.check("a player's share ends at once when they are out", function()
    local before, after
    for point = 0, FF_EV_points - 1 do
        if FF_EV_pointAt[point] == FF_EV_outAt[7] and FF_EV_pointEnds[point] then before = point end
    end
    after = before + 1
    T.eq(FF_EV_pointAt[after], FF_EV_outAt[7], "two points at the same second")
    T.ok(FF_EV_share[before * 13 + 7] > 0.1, "slot 7 before it")
    T.eq(FF_EV_share[after * 13 + 7], 0.0, "slot 7 after it")
    T.ok(FF_EV_share[(FF_EV_points - 1) * 13 + 4] > 0.0, "slot 4 played to the end")
end)
T.check("the events tell the match", function()
    local seen = {}
    for i = 0, FF_EV_events - 1 do
        seen[#seen + 1] = FF_EV_eventKind[i] .. ":" .. FF_EV_eventSlot[i] .. ":" .. FF_EV_eventN[i]
    end
    local all = " " .. table.concat(seen, " ") .. " "
    T.ok(all:find(" " .. FF_ML_TIERED .. ":1:" .. FF_ML_tier[FF_ML_TroopOfBase(T.id("h013"))] .. " ", 1, true), "slot 1's base tier: " .. all)
    T.ok(all:find(" " .. FF_ML_FELL .. ":7:0 ", 1, true), "slot 7's base")
    T.ok(all:find(" " .. FF_ML_FIRST .. ":1:1 ", 1, true), "the first hero kill")
    T.eq(FF_EV_eventKind[FF_EV_events - 1], FF_ML_END, "the last one is the win")
    T.eq(FF_EP_EventText(FF_EV_events - 1), "Alpha: final strike", "who won it")
end)

T.advance(1)
FF_oc_mode[13], FF_oc_focus[13] = 1, 2
T.advance(3)
T.check("it begins with the winners", function()
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.ok(FF_EP_page[1].visible and not FF_EP_page[2].visible, "on the screen")
end)
T.check("a number that is 0 gets no place, except the fewest losses", function()
    local want, none = 0, 0
    for k = 0, 9 do
        local key = FF_EP_youKey[k]
        if FF_EV_Stat(1, key) == 0 and FF_EP_Medal(1, key) == 0 then want = want + 1 end
    end
    for _, f in ipairs(T.frames()) do
        if f.parent == FF_EP_page[3] and f.text:find("None", 1, true) then none = none + 1 end
        T.ok(not f.text:gsub("|c%x%x%x%x%x%x%x%x", ""):find("^0%% of the team"), "no part of nothing")
    end
    T.ok(want > 0, "slot 1 has numbers that are 0")
    T.eq(none, want, "numbers without a place")
end)
T.check("the first three of a number get gold, silver and bronze, nobody gets one for nothing", function()
    local won = 0
    for slot = 1, 12 do
        for k = 0, 9 do
            local key = FF_EP_youKey[k]
            local medal, place, n = FF_EP_Medal(slot, key), FF_EV_Rank(slot, key), FF_EV_Stat(slot, key)
            local good = place <= 3 and place < FF_EV_players
            if FF_EV_FewIsGood(key) then good = good and FF_EP_Stayed(slot) else good = good and n > 0 end
            T.eq(medal, good and place or 0, "slot " .. slot .. " number " .. key)
            if medal > 0 then won = won + 1 end
        end
    end
    T.ok(won > 0, "somebody won a medal")
end)
T.check("a click on End game does nothing in the first seconds", function()
    T.ok(FF_ES_ready and FF_ES_ticks < FF_ES_LOCK, "it is there, and dim")
    T.clickFrame(1, FF_EP_leave)
    T.eq(T.result(1), nil, "slot 1 is still in the game")
end)
T.check("the camera of a watcher no longer follows a hero", function() T.eq(FF_oc_mode[13], 0, "slot 14") end)
T.clickFrame(4, FF_EP_tab[2])
T.clickFrame(4, FF_EP_next)
T.clickFrame(4, FF_EP_next)
T.advance(1)
T.check("a player who clicks a tab and the arrow goes there alone", function()
    T.eq(FF_ES_page[3], 4, "page of slot 4")
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.ok(FF_EP_page[1].visible, "slot 1 still sees the winners")
end)
T.advance(90)
T.check("no page turns by itself", function()
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.eq(FF_ES_page[3], 4, "page of slot 4")
end)
T.check("the game stays open for the players, and the bot is sent out", function()
    T.eq(T.result(1), nil, "slot 1")
    T.eq(T.result(4), nil, "slot 4")
    T.eq(T.result(13), "defeat", "the bot")
end)

T.key(1, OSKEY_LEFT)
T.check("there is no page before the first one", function() T.eq(FF_ES_page[0], 1, "page of slot 1") end)
T.wheel(1, FF_EP_tab[3], -1.0)
T.wheel(1, FF_EP_tab[3], -1.0)
T.check("the mouse wheel over the strip turns one page at a time", function() T.eq(FF_ES_page[0], 2, "page of slot 1") end)
T.key(1, OSKEY_TAB)
T.key(1, OSKEY_LEFT)
T.advance(0.2)
T.check("the keys turn the pages, too", function()
    T.eq(FF_ES_page[0], 2, "page of slot 1")
    T.ok(FF_EP_page[2].visible, "on the screen")
end)
T.check("the bands fill the picture without a hole, the winners at the top", function()
    for point = 0, FF_EV_points - 1 do
        local y, teams = FF_EP_CHART_Y, 0
        for n = 0, FF_EP_bands - 1 do
            local at = point * 13 + FF_EP_band[n]
            if FF_EV_share[at] > 0 then
                T.ok(FF_EP_top[at] - y < FF_EP_GAP + 0.01 and FF_EP_top[at] >= y - 0.01, "point " .. point .. " slot " .. FF_EP_band[n])
                y, teams = FF_EP_low[at], teams + 1
            end
        end
        T.ok(math.abs(y - FF_EP_CHART_Y - FF_EP_CHART_H) < 0.01, "the last band ends at the bottom")
    end
    T.eq(FF_EP_band[0], 1, "slot 1 is the first")
end)

local spot
for _, f in ipairs(T.frames()) do
    if f.tooltip == FF_EP_spot[FF_EP_SPOTS - 1] then spot = f end
end
T.hover(spot)
T.advance(0.2)
T.check("the mouse over the picture shows how everybody stood there", function()
    T.ok(T.frameVisible(FF_EP_tip), "the panel")
    T.ok(FF_EP_tipShare[7].text:find("out", 1, true), "slot 7: " .. FF_EP_tipShare[7].text)
    T.ok(FF_EP_tipShare[1].text:find("%d%%"), "slot 1: " .. FF_EP_tipShare[1].text)
end)
T.hover(nil)
T.advance(0.2)
T.check("and nothing when it is elsewhere", function() T.ok(not T.frameVisible(FF_EP_tip), "the panel") end)

T.clickFrame(1, FF_EP_next)
T.clickFrame(1, FF_EP_next)
T.advance(0.2)
T.clickFrame(1, FF_EP_rowButton[2])
T.check("a click on a player shows their best numbers and what their hero carried last", function()
    T.ok(FF_EP_whoName.text:find("Delta", 1, true), "the name: " .. FF_EP_whoName.text)
    local hasBought = false
    for place = 0, 5 do
        if carried[place] == GetObjectName(T.id("I003")) then hasBought = true end
        T.eq(FF_EP_whoItemName[place].text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), carried[place], "place " .. place)
    end
    T.ok(hasBought, "the bought item I003 is carried and shown")
end)
T.clickFrame(1, FF_EP_next)
T.clickFrame(1, FF_EP_next)
T.check("there is no page after the last one", function() T.eq(FF_ES_page[0], 5, "page of slot 1") end)
T.check("the awards of a short match stand in one row", function()
    T.eq(FF_EP_awards, 3, "gold sent, hero kills and fewest hero deaths")
    for i = 1, FF_EP_awards - 1 do T.eq(FF_EP_cardY[i], FF_EP_cardY[0], "height of card " .. i) end
end)
T.clickFrame(14, FF_EP_tab[3])
T.check("a watcher goes through everybody's base", function()
    T.eq(FF_ES_page[13], 3, "page")
    local seen = { FF_ES_shown[13] }
    for _ = 1, 3 do
        T.clickFrame(14, FF_EP_after)
        seen[#seen + 1] = FF_ES_shown[13]
    end
    T.eq(table.concat(seen, " "), "1 2 4 7", "players")
    T.clickFrame(14, FF_EP_after)
    T.eq(FF_ES_shown[13], 1, "and around")
    T.ok(FF_ES_rising[7] >= 0, "their bases rise")
end)
T.check("a player only sees their own", function()
    T.clickFrame(2, FF_EP_after)
    T.eq(FF_ES_shown[1], 2, "slot 2")
end)

T.clickFrame(1, FF_EP_leave)
T.clickFrame(2, FF_EP_leave)
T.leave(1)
T.leave(2)
T.advance(30)
T.check("whoever leaves has their result, and the win stays with team 1", function()
    T.eq(T.result(1), "victory", "slot 1")
    T.eq(T.result(2), "victory", "slot 2")
    T.eq(T.result(4), nil, "slot 4 still watches")
    T.eq(#T.events("winner"), 1, "winner rows")
    T.ok(T.winner():find("^team1,"), "winner")
end)
T.clickFrame(4, FF_EP_leave)
T.check("the beaten player leaves with a defeat", function() T.eq(T.result(4), "defeat", "slot 4") end)
T.checkFileShape()
