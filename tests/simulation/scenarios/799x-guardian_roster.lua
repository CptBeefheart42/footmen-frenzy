-- Guardian switched on (heroes.guardian = true): the hero is back in the roster, its taverns and the Single Draft
-- hero area. Without the setting (every other build) hero_rotation checks that Guardian is left out.
T.lobby()
T.boot()
local placed = #T.unitsOf(PLAYER_NEUTRAL_PASSIVE + 1, "H043")    -- the hero area's units, before any mode moves them
T.advance(20)

local function rosterIndex(code)
    for index = 1, udg_total_hero_count do
        if udg_hero_type[index] == T.id(code) then return index end
    end
    return nil
end

T.check("Guardian is the last hero of the roster", function()
    T.eq(udg_total_hero_count, 91, "heroes in the roster")
    T.eq(rosterIndex("H043"), 91, "Guardian's roster index")
    T.eq(rosterIndex("N00H"), 72, "Sylvanus's roster index")
    T.eq(udg_hero_category[91], 15, "Guardian's Single Draft category")
end)
T.check("Guardian can be bought and drafted", function()
    T.ok(not MF_HeroDisabled(T.id("H043")), "Guardian excluded from taverns")
    T.eq(placed, 1, "Guardians placed in the Single Draft hero area")
end)
