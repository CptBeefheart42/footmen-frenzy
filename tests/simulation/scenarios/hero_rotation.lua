-- Each map sources random picks and repicks from this roster.
T.lobby()
T.boot()
local guardiansPlaced = #T.unitsOf(PLAYER_NEUTRAL_PASSIVE + 1, "H043")
T.advance(20)
local retired = {"HMu1", "HDk1", "HVg1", "HTf1", "HOr1", "HGr1"}
T.check("retired heroes are absent from the playable roster", function()
    for _, code in ipairs(retired) do
        for index = 1, udg_total_hero_count do
            T.ok(udg_hero_type[index] ~= T.id(code), code .. " at roster index " .. index)
        end
        if T.map == "799x" then
            T.ok(MF_HeroDisabled(T.id(code)), code .. " excluded from taverns")
        else
            T.ok(SoloFootsIsNoMuteHeroType(T.id(code)), code .. " excluded from Solo taverns")
        end
    end
end)
T.check("Guardian is left out of the roster, the taverns and Single Draft unless switched on", function()
    T.eq(udg_total_hero_count, 90, "heroes in the roster")
    for index = 1, udg_total_hero_count do
        T.ok(udg_hero_type[index] ~= T.id("H043"), "Guardian at roster index " .. index)
    end
    T.eq(guardiansPlaced, 0, "Guardians placed in the Single Draft hero area")
    if T.map == "799x" then
        T.ok(MF_HeroDisabled(T.id("H043")), "Guardian excluded from taverns")
    else
        T.ok(SoloFootsIsNoMuteHeroType(T.id("H043")), "Guardian excluded from Solo taverns")
    end
end)
T.check("Twisted Fate cannot be spawned with the former chat command", function()
    udg_mode_debugmode = true
    T.chat(1, "-tf")
    T.eq(#T.unitsOf(1, "HTf1"), 0, "no Twisted Fate")
end)
