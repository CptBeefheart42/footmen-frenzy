-- "-endscreen" in debug mode shows the whole end screen in the running game, with sample heroes for players who have none,
-- and gives the game back on "Back to the game".
T.lobby({ [1] = { name = "Tester#30001" }, [2] = { name = "Helper#30002" } })
T.boot()
T.advance(30)
T.chat(1, "-endscreen 3")
T.advance(5)
T.check("without debug mode the command does nothing", function() T.ok(not FF_ES_on, "no show") end)

T.chat(1, "-debug")
T.advance(1)
local foot = T.unit(1, T.footman())
local window, over = CreateTimerDialog(udg_timer_colossal), CreateTimerDialog(udg_timer_repick)
TimerDialogDisplay(window, true)
TimerDialogDisplay(over, true)
udg_timer_window_colossal, udg_timer_window_repick = window, over
TimerStart(udg_timer_colossal, 600.0, false, nil)
TimerStart(udg_timer_repick, 20.0, false, nil)
local function scores()
    local all = {}
    for slot = 1, 12 do
        -- the running game goes on sending footmen
        all[slot] = { units = #T.unitsOf(slot) - #T.unitsOf(slot, T.footman()), stats = table.concat({ udg_unit_kills[slot], udg_hero_kills[slot],
            GetPlayerScore(Player(slot - 1), PLAYER_SCORE_UNITS_TRAINED), GetPlayerScore(Player(slot - 1), PLAYER_SCORE_UNITS_KILLED) }, " ") }
    end
    return all
end
local before = scores()
T.chat(1, "-endscreen 3")
T.advance(5)
T.check("nobody in the scene counts for a player", function()
    for _, u in ipairs(T.wearing(FF_WN_cast)) do
        T.eq(GetOwningPlayer(u), Player(PLAYER_NEUTRAL_PASSIVE), "owner of " .. T.str(u.typeId))
    end
    for slot, now in ipairs(scores()) do
        T.eq(now.units, before[slot].units, "units of slot " .. slot)
        T.eq(now.stats, before[slot].stats, "numbers of slot " .. slot)
    end
end)
T.check("the scene runs with three sample heroes and an army", function()
    T.ok(FF_WN_clock > 3, "the scene runs")
    T.eq(FF_WN_count, 3, "winners")
    T.eq(T.str(GetUnitTypeId(FF_WN_hero[1])), "H00A", "the hero in the middle")
    T.eq(#T.wearing(FF_WN_army), 36, "units")
    T.ok(IsUnitHidden(foot), "the running game's units are hidden")
    T.ok(not IsTimerDialogDisplayed(window), "the map's timer window is hidden")
end)

SelectUnit(udg_base[1], true)
T.advance(0.1)
T.check("nothing in the game behind the pages can be commanded", function()
    T.ok(not IsUnitSelected(udg_base[1], Player(0)), "the base is not selected")
end)

T.check("the six awards stand in two rows of three", function()
    T.eq(FF_EP_awards, 6, "awards")
    for i = 0, 5 do
        T.eq(FF_EP_cardX[i], FF_EP_cardX[i % 3], "column of card " .. i)
        T.eq(FF_EP_cardY[i], FF_EP_cardY[0] + (i > 2 and FF_EP_CARD_H + 16 or 0), "row of card " .. i)
    end
end)

T.advance(120)
T.check("the page stays until somebody turns it or goes back to the game", function()
    T.eq(FF_ES_page[0], 1, "page of slot 1")
    T.eq(FF_ES_page[1], 1, "page of slot 2")
end)

T.clickFrame(2, FF_EP_resume)
T.advance(10)
T.check("afterwards the scenes are gone and the game goes on", function()
    T.ok(not FF_ES_on, "no show")
    T.eq(FF_WN_clock, -1.0, "clock")
    T.eq(#T.wearing(FF_WN_cast), 0, "cast")
    T.eq(FF_WN_props, 0, "treasure")
    T.eq(FF_WN_halo[1], nil, "the halo")
    for slot, now in ipairs(scores()) do T.eq(now.stats, before[slot].stats, "numbers of slot " .. slot) end
    T.ok(not IsUnitHidden(foot), "the running game's units are back")
    T.ok(IsTimerDialogDisplayed(window), "the map's timer window is back")
    T.ok(not IsTimerDialogDisplayed(over), "but not the one whose time ran out")
    T.ok(udg_player_active[1], "slot 1 still plays")
end)

T.upgrade(udg_base[1], "h00X")
T.buyItem(T.unit(1, "H005"), T.shop("n01B"), "I00I")
T.advance(6)
T.eq(FF_WN_scene, "city", "what surrounds the winners by default")
T.chat(1, "-endscreen forest")
T.advance(4)
T.check("a word at the end chooses the surroundings", function() T.eq(FF_WN_scene, "forest", "the scene") end)
T.check("it can be shown again", function()
    T.ok(FF_WN_clock > 0, "the scene runs again")
    T.eq(FF_WN_slot[0], 1, "for the player's own team")
end)
T.check("the army is only what the team really teched to, not what teammates at tier 0 might have had", function()
    local count = {}
    for _, u in ipairs(T.wearing(FF_WN_army)) do
        local id = T.str(u.typeId)
        count[id] = (count[id] or 0) + 1
    end
    T.eq(count.e004, 36, "dark dryads of slot 1")
    T.eq(count.n01Z, 8, "penguins of the Talisman of Chaos that have no place on the gold")
    T.eq(#T.wearing(FF_WN_army), 44, "all units")
end)
T.check("the penguins of a Talisman of Chaos stand on the gold", function()
    T.eq(FF_WN_Penguins(1), 13, "called by slot 1: 12, and one from the made-up match's Penguin Stone")
    T.eq(FF_WN_goldPlaces, 0, "free places on the gold")
end)
