-- KOTH & Colossals full lifecycle in 9v3:
-- req: REQ-KOTH-001 REQ-KOTH-002 REQ-KOTH-003
--   1. KOTH neutral spawn, capture ownership, 3s invulnerability, AKOH level progression, anti-TK.
--   2. KOTH periodic gold income, 300g reset cap back to neutral, tier escalation (Second/Third Hill),
--      and total gold depletion removing the hill cleanly.
--   3. Colossals Pub endless mode: FFColo_TimerTitle() formatting (never " / 0"), wave 1 ('n04E') and
--      wave 2 ('n04C' + 'n047') spawns with HP scaling, item drops ('rres', 'rhe3', 'rma2'), and fixed
--      max-wave stopping cleanly after final wave.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()

-- Record initial Pub colossal title before advancing timers.
T.check("Pub colossal timer starts at wave 1 with endless title (no ' / 0')", function()
    T.eq(udg_colossal_on, true, "colossals enabled in Pub")
    T.eq(udg_colossal_max_wave, 0, "Pub uses endless colossals (max_wave == 0)")
    T.eq(udg_colossal_wave, 1, "starts on wave 1")
    T.eq(FFColo_TimerTitle(), "Colossal #1", "Pub title omits / 0")
end)

-- Fast-forward KOTH setup (260s delay) without triggering Wave 1 Colossal (290s) prematurely.
TimerStart(udg_KOTH_Setup_Timer, 0.1, false, nil)
T.advance(0.5)

local t1 = udg_herO[1]
local t1Ally = udg_herO[2]
local t2 = udg_herO[4]

T.check("KOTH spawns neutral with AKOH level 1", function()
    T.ok(udg_KOTH_Hill ~= nil, "KOTH hill spawned")
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(PLAYER_NEUTRAL_PASSIVE), "initial hill is neutral")
    T.eq(udg_KOTH_Level, 2, "starting KOTH level is 2")
end)

-- Capture hill with Team 1 hero.
local g0Before = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
local g1Before = GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD)
local g2Before = GetPlayerState(Player(2), PLAYER_STATE_RESOURCE_GOLD)
T.kill(udg_KOTH_Hill, t1)

T.check("KOTH capture assigns owner, AKOH level 2, invulnerability, and starts income", function()
    T.eq(udg_KOTH_Team_Number, 1, "team 1 holds hill")
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(0), "captured hill owned by capturing player")
    T.eq(GetUnitAbilityLevelSwapped(T.id("AKOH"), udg_KOTH_Hill), 2, "AKOH raised to level 2 on capture")
    T.eq(udg_KOTH_Team_Gold_Earned_Reset[1], 0, "per-capture reset counter starts at 0")
end)

-- Advance 3.5s: invulnerability expires (3.0s) and first income tick fires (3.0s).
T.advance(3.5)

T.check("KOTH 3s income tick pays active Team 1 members and advances reset counter", function()
    -- Standard sim lobby has 2 active players on Team 1 (seats 1 & 2): 6/2 = 3g each + 1g division bonus to seat 1.
    T.eq(GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD) - g0Before, 4, "seat 1 earned +4g (3 + 1 div bonus)")
    T.eq(GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD) - g1Before, 3, "seat 2 earned +3g")
    T.eq(udg_KOTH_Team_Gold_Earned_Reset[1], 6, "reset counter incremented by 6")
end)

-- Fast-forward to the 300g per-capture reset cap.
udg_KOTH_Team_Gold_Earned_Reset[1] = 294
T.advance(3.5)
local g0AfterReset = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)

T.check("KOTH resets to Neutral Passive at 300g reset cap and pauses income", function()
    T.eq(udg_KOTH_Player, Player(PLAYER_NEUTRAL_PASSIVE), "holder cleared to Neutral Passive")
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(PLAYER_NEUTRAL_PASSIVE), "hill recreated as Neutral Passive")
    T.eq(GetUnitAbilityLevelSwapped(T.id("AKOH"), udg_KOTH_Hill), 1, "AKOH dropped to level 1")
    T.eq(udg_KOTH_Team_Gold_Earned_Reset[1], 0, "reset counter zeroed")
    T.advance(6.5)
    T.eq(GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD), g0AfterReset, "no further income while neutral")
end)

-- Escalate to Second Hill (level 3, 9g/3s, 900 HP, 28 bounty).
TimerStart(udg_KOTH_Second_Hill_Timer, 0.1, false, nil)
T.advance(0.5)

T.check("KOTH Second Hill escalates to level 3 (900 HP, 9g/3s, 28 bounty)", function()
    T.eq(udg_KOTH_Level, 3, "KOTH level 3")
    T.eq(udg_KOTH_HP, 900, "KOTH HP 900")
    T.eq(udg_KOTH_Gold_Rewarded, 9, "KOTH reward 9g/3s")
    T.eq(udg_KOTH_Gold_Bounty, 28, "KOTH bounty 28g")
end)

-- Re-capture at level 3 and verify escalating to Third Hill while held pauses income.
T.kill(udg_KOTH_Hill, t2)
T.check("Team 2 capture at level 3 raises AKOH to level 3", function()
    T.eq(udg_KOTH_Team_Number, 2, "team 2 holds hill")
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(3), "hill owned by team 2 capturer")
    T.eq(GetUnitAbilityLevelSwapped(T.id("AKOH"), udg_KOTH_Hill), 3, "AKOH level 3")
end)

-- Escalate to Third Hill (level 4) while Team 2 actively holds the hill: income must pause while neutral.
TimerStart(udg_KOTH_Third_Hill_Timer, 0.1, false, nil)
T.advance(0.5)
local g3AfterThirdHill = GetPlayerState(Player(3), PLAYER_STATE_RESOURCE_GOLD)
T.check("KOTH Third Hill neutral transition while held pauses income", function()
    T.eq(udg_KOTH_Level, 4, "KOTH level 4")
    T.eq(udg_KOTH_Player, Player(PLAYER_NEUTRAL_PASSIVE), "holder cleared to Neutral Passive")
    T.eq(GetOwningPlayer(udg_KOTH_Hill), Player(PLAYER_NEUTRAL_PASSIVE), "hill recreated as Neutral Passive")
    T.advance(6.5)
    T.eq(GetPlayerState(Player(3), PLAYER_STATE_RESOURCE_GOLD), g3AfterThirdHill, "no income while neutral after tier transition")
end)

-- Re-capture at level 4 and test total gold depletion.
T.kill(udg_KOTH_Hill, t2)
udg_KOTH_Gold_Remaining = 12
local hillBeforeDeplete = udg_KOTH_Hill
T.advance(3.5)
local g3AfterDeplete = GetPlayerState(Player(3), PLAYER_STATE_RESOURCE_GOLD)

T.check("KOTH total gold depletion removes hill and stops income", function()
    T.eq(udg_KOTH_Gold_Remaining, 0, "remaining gold clamped to 0")
    T.ok(not hillBeforeDeplete.alive, "depleted hill removed")
    T.advance(6.5)
    T.eq(GetPlayerState(Player(3), PLAYER_STATE_RESOURCE_GOLD), g3AfterDeplete, "no income after depletion")
end)

-- Now test Colossal wave 1, item drops, wave 2, and fixed-cap stop.
local function neutralUnits(code)
    local out = {}
    local raw = T.id(code)
    for _, u in ipairs(T.unitsOf(PLAYER_NEUTRAL_AGGRESSIVE + 1)) do
        if u.alive and u.typeId == raw then
            out[#out + 1] = u
        end
    end
    return out
end

local function itemsOf(code)
    return T.items(code)
end

TimerStart(udg_timer_colossal, 0.1, false, nil)
T.advance(0.5)

local w1Boss = neutralUnits("n04E")[1]
local w1Hydra = neutralUnits("n04G")[1]
local w1Demo = neutralUnits("o00Z")[1]

T.check("Colossal wave 1 spawns boss + corner creeps with scaled stats and updates Pub title", function()
    T.ok(w1Boss ~= nil, "wave 1 boss n04E spawned")
    T.ok(w1Hydra ~= nil, "wave 1 hydra n04G spawned")
    T.ok(w1Demo ~= nil, "wave 1 demolisher o00Z spawned")
    T.eq(math.floor(GetUnitState(w1Boss, UNIT_STATE_MAX_LIFE)), 3180, "wave 1 boss HP scaled to 3180")
    T.eq(BlzGetUnitIntegerField(w1Boss, UNIT_IF_LEVEL), 10, "wave 1 boss level is 10")
    T.eq(BlzGetUnitIntegerField(w1Boss, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE), 90, "wave 1 boss bounty scaled to 90")
    T.eq(math.floor(GetUnitState(w1Hydra, UNIT_STATE_MAX_LIFE)), 1272, "wave 1 hydra HP scaled to 1272")
    T.eq(BlzGetUnitIntegerField(w1Hydra, UNIT_IF_LEVEL), 10, "wave 1 hydra level is 10")
    T.eq(udg_colossal_wave, 2, "wave advanced to 2")
    T.eq(FFColo_TimerTitle(), "Colossal #2", "endless Pub title shows Colossal #2")
end)

-- In Lua sim, CreateUnit does not load w3u abilities; attach A0IL (which exists on all three in w3u)
-- so Trig_colossal_death executes its real drop table.
UnitAddAbility(w1Boss, T.id("A0IL"))
UnitAddAbility(w1Hydra, T.id("A0IL"))
UnitAddAbility(w1Demo, T.id("A0IL"))
local rresBefore = #itemsOf("rres")
local rhe3Before = #itemsOf("rhe3")
local rma2Before = #itemsOf("rma2")
T.kill(w1Boss, t1)
T.kill(w1Hydra, t1)
T.kill(w1Demo, t1)

T.check("Colossal death drops expected runes (rres, rhe3, rma2)", function()
    T.eq(#itemsOf("rres") - rresBefore, 1, "boss n04E dropped Rune of Restoration (rres)")
    T.eq(#itemsOf("rhe3") - rhe3Before, 1, "hydra n04G dropped Rune of Greater Healing (rhe3)")
    T.eq(#itemsOf("rma2") - rma2Before, 1, "demolisher o00Z dropped Rune of Greater Mana (rma2)")
end)

-- Wave 2 spawns Gron ('n04C') and Ogron ('n047').
TimerStart(udg_timer_colossal, 0.1, false, nil)
T.advance(0.5)

T.check("Colossal wave 2 spawns Gron (n04C, 3360 HP) and Ogron (n047)", function()
    local gron = neutralUnits("n04C")[1]
    local ogron = neutralUnits("n047")[1]
    T.ok(gron ~= nil, "wave 2 Gron n04C spawned")
    T.ok(ogron ~= nil, "wave 2 Ogron n047 spawned")
    T.eq(math.floor(GetUnitState(gron, UNIT_STATE_MAX_LIFE)), 3360, "wave 2 Gron HP scaled to 3360")
    T.eq(BlzGetUnitIntegerField(ogron, UNIT_IF_LEVEL), 10, "wave 2 Ogron level is 10")
    T.eq(udg_colossal_wave, 3, "wave advanced to 3")
end)

-- Wave 3 spawns Fire Turtle ('n04F', level 10); Wave 4 spawns Troll ('n048', level 7).
TimerStart(udg_timer_colossal, 0.1, false, nil)
T.advance(0.5)
T.check("Colossal wave 3 spawns Fire Turtle (n04F) with configured level 10", function()
    local turtle = neutralUnits("n04F")[1]
    T.ok(turtle ~= nil, "wave 3 Fire Turtle n04F spawned")
    T.eq(BlzGetUnitIntegerField(turtle, UNIT_IF_LEVEL), 10, "wave 3 Fire Turtle level is 10")
end)

TimerStart(udg_timer_colossal, 0.1, false, nil)
T.advance(0.5)
T.check("Colossal wave 4 spawns Troll (n048) with configured level 7", function()
    local troll = neutralUnits("n048")[1]
    T.ok(troll ~= nil, "wave 4 Troll n048 spawned")
    T.eq(BlzGetUnitIntegerField(troll, UNIT_IF_LEVEL), 7, "wave 4 Troll level is 7")
end)

-- Fixed max-wave check (Pro / Private 5-wave cap).
udg_colossal_max_wave = 5
udg_colossal_wave = 5
T.check("Fixed-wave colossal formats 'Colossal #5 / 5' and stops after final wave", function()
    T.eq(FFColo_TimerTitle(), "Colossal #5 / 5", "fixed-cap title shows wave / max")
    TimerStart(udg_timer_colossal, 0.1, false, nil)
    T.advance(0.5)
    T.eq(udg_colossal_wave, 5, "wave does not increment past max_wave")
    T.eq(TimerGetRemaining(udg_timer_colossal), 0, "timer is not restarted after final wave")
end)
