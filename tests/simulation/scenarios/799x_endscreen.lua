-- The end screen (projects/799x/addons/49e-endshow.j) after a won game: its pages turn by themselves, everybody can turn
-- their own, and it stays until a player leaves. Only the league's bot gets the map's own end window.
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [4] = { name = "Delta#4444" },
    [7] = { name = "Golf#7777" }, [13] = { name = "MangoThief#115445", observer = true, team = 4 } })
T.boot()
T.advance(60)
T.pickHeroes()
T.advance(60)

-- Slot 1 upgrades the base and slot 2 sends gold. Slot 7 loses the hero and the base first, slot 4 at the end.
local foot = T.unitsOf(1, T.footman())[1]
T.upgrade(udg_base[1], "h013")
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
T.check("the shares of everybody who still plays add up to one", function()
    for step = 0, FF_EV_COLUMNS - 1 do
        local sum = 0
        for slot = 1, 12 do sum = sum + FF_EV_share[step * 13 + slot] end
        T.ok(math.abs(sum - 1) < 0.001, "step " .. step)
    end
    T.eq(FF_EV_share[(FF_EV_COLUMNS - 1) * 13 + 7], 0.0, "slot 7 has nothing at the end")
end)
T.check("the moments tell the match", function()
    local kinds = {}
    for i = 0, FF_EV_moments - 1 do kinds[#kinds + 1] = FF_EV_momentKind[i] end
    T.eq(kinds[#kinds], FF_ML_END, "the last one is the win")
    T.ok(FF_EV_momentText[FF_EV_moments - 1]:find("Final strike by Alpha. Team 1 wins", 1, true), "who won it")
end)

T.advance(5)
T.check("it begins with the winners", function()
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.ok(FF_EP_page[1].visible and not FF_EP_page[2].visible, "on the screen")
end)
T.check("a number that is 0 gets no place, except the fewest losses", function()
    local want, none = 0, 0
    for k = 0, 9 do
        local key = FF_EP_youKey[k]
        if FF_EV_Stat(1, key) == 0 and not (FF_EV_FewIsGood(key) and FF_EV_Rank(1, key) == 1) then want = want + 1 end
    end
    for _, f in ipairs(T.frames()) do
        if f.parent == FF_EP_page[3] and f.text:find("None", 1, true) then none = none + 1 end
        T.ok(not f.text:gsub("|c%x%x%x%x%x%x%x%x", ""):find("^0%% of the team"), "no part of nothing")
    end
    T.ok(want > 0, "slot 1 has numbers that are 0")
    T.eq(none, want, "numbers without a place")
end)
T.clickFrame(4, FF_EP_tab[4])
T.advance(1)
T.check("a player who clicks a tab goes there alone", function()
    T.eq(FF_ES_page[3], 4, "page of slot 4")
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.ok(FF_EP_page[1].visible, "slot 1 still sees the winners")
end)
T.advance(90)
T.check("the pages turn by themselves up to the last, but not for someone who turned them", function()
    T.eq(FF_ES_page[0], 5, "page of slot 1")
    T.eq(FF_ES_page[3], 4, "page of slot 4")
end)
T.check("the game stays open for the players, and the bot is sent out", function()
    T.eq(T.result(1), nil, "slot 1")
    T.eq(T.result(4), nil, "slot 4")
    T.eq(T.result(13), "defeat", "the bot")
end)

T.clickFrame(1, FF_EP_tab[2])
T.advance(0.2)
T.clickFrame(1, FF_EP_markButton[0])
T.advance(0.2)
T.check("a click on a moment shows the match as it stood then", function()
    T.ok(FF_EP_nowClock.text:find(FF_FR_Clock(FF_EV_momentAt[0]), 1, true), "the clock")
end)
T.clickFrame(1, FF_EP_tab[4])
T.advance(0.2)
T.clickFrame(1, FF_EP_rowButton[1])
T.check("a click on a player shows their best numbers", function()
    T.ok(FF_EP_whoName.text:find("Bravo", 1, true), "the name")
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
