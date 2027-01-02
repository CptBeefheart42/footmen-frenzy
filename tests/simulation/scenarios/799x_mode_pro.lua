-- Pro, the host's second button: all-player vote between 5 and 10 colossal waves (tie / default = 10), Single Draft,
-- start gold 275, pooling from start (with threshold support), no starting beast scroll / invis potion / brews,
-- autosend foots at mass, no auto beast at mass, and tech delay (not available from start).
local M = require("modes")
M.boot()
M.pick("pro")
M.voteProColos(1, 5)
M.voteProColos(2, 10)
-- slot 4 doesn't vote -> 1-1 tie resolves to 10 waves after 10 s
local started = M.untilStarted(12)
local gold = T.gold(1)

T.check("Pro vote resolves on timer", function() T.ok(started, "game started") end)
M.checkStart(gold, 275)
T.check("the end screen names the mode", function() T.eq(FF_EV_ModeName(), "Pro game", "mode") end)
T.check("tied colossal vote defaults to 10 waves", function()
    T.eq(udg_colossal_on, true, "colossals on")
    T.eq(udg_colossal_max_wave, 10, "10 colossal waves")
end)
M.checkNoRandomHero()
M.checkTaverns("SD")

T.pickHeroes()
T.check("starting items: no beast scroll, no invis potion, no brews (keeps TP + amulet)", function()
    local h = udg_herO[1]
    T.ok(h ~= nil, "slot 1 hero")
    T.ok(UnitHasItemOfTypeBJ(h, T.id("stwp")), "has TP")
    T.ok(UnitHasItemOfTypeBJ(h, T.id("I001")), "has Amulet of Power")
    T.ok(not UnitHasItemOfTypeBJ(h, T.id("I01C")), "no starting beast scroll")
    T.ok(not UnitHasItemOfTypeBJ(h, T.id("pinv")), "no starting invis potion")
    T.ok(not UnitHasItemOfTypeBJ(h, T.id("hslv")), "no starting brews")
end)

T.check("tech not available from start; autosend enabled", function()
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00D"), true), 0, "R00D locked at start")
    T.eq(udg_autosend[1], true, "autosend enabled")
    local base = T.unitsOf(1, "hbar")[1]
    T.ok(base, "base")
    T.ok(GetUnitAbilityLevel(base, T.id("A06Y")) > 0, "autosend ON ability A06Y")
end)

T.advance(1)
T.check("pooling from start: PBI is inactive", function()
    T.eq(PBI_Active(), false, "PBI_Active")
end)
M.checkTradingOpen(true, "right after the start")
M.checkAlliesOnly(true, "right after the start")
M.checkPoolDialog(true, "right after the start")
M.checkAutopool("right after the start")
T.check("pooling from start: the autopool keeps back the threshold the player set", function()
    M.keep150(1)
    local left, moved = M.autopool(1, 2, 1000)
    T.eq(left, 150, "gold kept by slot 1")
    T.eq(moved, 850, "gold arrived at slot 2")
end)

-- Wait until mass starts (~90s) and verify no auto beast at mass & footmen autosend
local mass_waited = 0
while not udg_mass_active and mass_waited < 120 do
    T.advance(1)
    mass_waited = mass_waited + 1
end
T.check("at mass: no auto beast dummy/roar and footmen autosend", function()
    T.ok(udg_mass_active, "mass started")
    T.eq(GetTriggerExecCount(gg_trg_Mass_START), 1, "Mass_START ran")
    T.eq(udg_autosend[1], true, "autosend still enabled")
    local foots = T.unitsOf(1, "hfoo")
    T.ok(#foots > 0, "slot 1 has footmen")
    for _, f in ipairs(foots) do
        T.eq(GetUnitAbilityLevel(f, T.id("Broa")), 0, "footman has no roar buff")
    end
end)

-- Verify Pro tech delays match Pub: T1 at 4:00 (240 s), T2 at 9:00 (540 s), T3 at 12:00 (720 s).
T.advance(160)
T.check("Pro T1 unlocks at 240 s while T2 and T3 remain locked", function()
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00D"), true), 1, "R00D (T1) unlocked after 240 s")
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00G"), true), 0, "R00G (T2) still locked before 540 s")
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00E"), true), 0, "R00E (T3) still locked before 720 s")
end)
T.advance(300)
T.check("Pro T2 unlocks at 540 s while T3 remains locked", function()
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00G"), true), 1, "R00G (T2) unlocked after 540 s")
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00E"), true), 0, "R00E (T3) still locked before 720 s")
end)
T.advance(180)
T.check("Pro T3 unlocks at 720 s", function()
    T.eq(GetPlayerTechCount(T.player(1), T.id("R00E"), true), 1, "R00E (T3) unlocked after 720 s")
end)

T.flush()
M.checkModes({ sel = 3, pub = 1, inhouse = 0, pro = 1, colossal = 10 })
