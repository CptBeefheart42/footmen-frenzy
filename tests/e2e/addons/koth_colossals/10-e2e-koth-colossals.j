// e2e scenario "koth_colossals": real WC3 3.0 verification of KOTH & Colossals in 9v3.
// req: REQ-KOTH-001 REQ-KOTH-002 REQ-KOTH-003
//   1. KOTH neutral spawn, capture ownership, 3s invulnerability, real AKOH/BKOH armor debuff ONLY on
//      holding team (not enemies), real anti-TK stop order on owner/ally while enemies damage the hill.
//   2. KOTH 3s gold income tick, 300g reset back to neutral (clearing BKOH & pausing income),
//      Second Hill escalation (Lv3, 900 HP, 9g/3s, -2 armor), and total gold depletion removing hill.
//   3. Colossals Pub endless mode: FFColo_TimerTitle() ("Colossal #1" -> "Colossal #2", never " / 0"),
//      wave 1 ('n04E', 3180 HP) & wave 2 ('n04C', 3360 HP + 'n047'), real A0IL death drops ('rres',
//      'rhe3', 'rma2'), and fixed max-wave cap stopping cleanly on wave 5.

globals
    unit FF_E2E_kcP0Foo = null
    unit FF_E2E_kcP1Foo = null
    unit FF_E2E_kcP3Foo = null
    unit FF_E2E_kcKiller1 = null
    unit FF_E2E_kcKiller2 = null
    integer FF_E2E_kcGold0 = 0
    integer FF_E2E_kcGold1 = 0
    integer FF_E2E_kcItemCount = 0
    integer FF_E2E_kcItemType = 0
    integer FF_E2E_kcItemCharges = 0
    real FF_E2E_kcLastDmg = 0.0
    boolean FF_E2E_kcP0Hit = false
    boolean FF_E2E_kcP1Hit = false
    boolean FF_E2E_kcP3Hit = false
    unit FF_E2E_kcP0Atk = null
    unit FF_E2E_kcP1Atk = null
    unit FF_E2E_kcP3Atk = null
    trigger FF_E2E_kcDmgTrig = null
endglobals

function FF_E2E_KcOnDmg takes nothing returns boolean
    local unit src = GetEventDamageSource()
    local unit tgt = GetTriggerUnit()
    set FF_E2E_kcLastDmg = GetEventDamage()
    if tgt == udg_KOTH_Hill and GetEventDamage() > 0.0 then
        if src == FF_E2E_kcP0Atk then
            set FF_E2E_kcP0Hit = true
        elseif src == FF_E2E_kcP1Atk then
            set FF_E2E_kcP1Hit = true
        elseif src == FF_E2E_kcP3Atk then
            set FF_E2E_kcP3Hit = true
        endif
    endif
    set src = null
    set tgt = null
    return false
endfunction

function FF_E2E_KcCountItemsCb takes nothing returns nothing
    local item it = GetEnumItem()
    if GetItemTypeId(it) == FF_E2E_kcItemType then
        set FF_E2E_kcItemCount = FF_E2E_kcItemCount + 1
        set FF_E2E_kcItemCharges = GetItemCharges(it)
    endif
    set it = null
endfunction

function FF_E2E_KcCountItemsAt takes integer rawId, real x, real y returns integer
    local rect r = Rect(x - 450.0, y - 450.0, x + 450.0, y + 450.0)
    set FF_E2E_kcItemType = rawId
    set FF_E2E_kcItemCount = 0
    set FF_E2E_kcItemCharges = 0
    call EnumItemsInRect(r, null, function FF_E2E_KcCountItemsCb)
    call RemoveRect(r)
    set r = null
    return FF_E2E_kcItemCount
endfunction

function FF_E2E_KcFindNeutral takes integer rawId returns unit
    local group g = CreateGroup()
    local unit u
    local unit found = null
    call GroupEnumUnitsOfPlayer(g, Player(PLAYER_NEUTRAL_AGGRESSIVE), null)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        if IsUnitAliveBJ(u) and GetUnitTypeId(u) == rawId then
            set found = u
            exitwhen true
        endif
    endloop
    call DestroyGroup(g)
    set g = null
    set u = null
    return found
endfunction

function FF_E2E_KcStep9CapFinish takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("colo_cap,wave=" + I2S(udg_colossal_wave) + ",rem=" + I2S(R2I(TimerGetRemaining(udg_timer_colossal))))
    call FF_E2E_Done()
endfunction

function FF_E2E_KcStep8Wave2 takes nothing returns nothing
    local unit gron
    local unit ogron
    call DestroyTimer(GetExpiredTimer())
    set gron = FF_E2E_KcFindNeutral('n04C')
    set ogron = FF_E2E_KcFindNeutral('n047')
    call FF_E2E_Row("colo_w2,gron=" + FF_E2E_Bool(gron != null) + ",gron_hp=" + I2S(R2I(GetUnitState(gron, UNIT_STATE_MAX_LIFE))) + ",ogron=" + FF_E2E_Bool(ogron != null) + ",wave=" + I2S(udg_colossal_wave))
    set gron = null
    set ogron = null
    // Fixed-cap check (Pro/Private 5-wave cap).
    set udg_colossal_max_wave = 5
    set udg_colossal_wave = 5
    call FF_E2E_Row("colo_cap_title,title=" + FFColo_TimerTitle())
    call TimerStart(udg_timer_colossal, 0.1, false, null)
    call FF_E2E_After(1.0, function FF_E2E_KcStep9CapFinish)
endfunction

function FF_E2E_KcStep7Wave1Drops takes nothing returns nothing
    local unit boss = FF_E2E_KcFindNeutral('n04E')
    local unit hydra = FF_E2E_KcFindNeutral('n04G')
    local unit demo = FF_E2E_KcFindNeutral('o00Z')
    local real bx = 0.0
    local real by = 0.0
    local real hx = 0.0
    local real hy = 0.0
    local real dx = 0.0
    local real dy = 0.0
    local integer rres = 0
    local integer rresChg = 0
    local integer rhe3 = 0
    local integer rma2 = 0
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("colo_w1,boss=" + FF_E2E_Bool(boss != null) + ",boss_hp=" + I2S(R2I(GetUnitState(boss, UNIT_STATE_MAX_LIFE))) + ",hydra=" + FF_E2E_Bool(hydra != null) + ",demo=" + FF_E2E_Bool(demo != null) + ",wave=" + I2S(udg_colossal_wave) + ",title=" + FFColo_TimerTitle())
    if boss != null then
        set bx = GetUnitX(boss)
        set by = GetUnitY(boss)
        call UnitDamageTarget(FF_E2E_kcKiller1, boss, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
        set rres = FF_E2E_KcCountItemsAt('rres', bx, by)
        set rresChg = FF_E2E_kcItemCharges
    endif
    if hydra != null then
        set hx = GetUnitX(hydra)
        set hy = GetUnitY(hydra)
        call UnitDamageTarget(FF_E2E_kcKiller1, hydra, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
        set rhe3 = FF_E2E_KcCountItemsAt('rhe3', hx, hy)
    endif
    if demo != null then
        set dx = GetUnitX(demo)
        set dy = GetUnitY(demo)
        call UnitDamageTarget(FF_E2E_kcKiller1, demo, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
        set rma2 = FF_E2E_KcCountItemsAt('rma2', dx, dy)
    endif
    call FF_E2E_Row("colo_drops,rres=" + I2S(rres) + ",rres_chg=" + I2S(rresChg) + ",rhe3=" + I2S(rhe3) + ",rma2=" + I2S(rma2))
    set boss = null
    set hydra = null
    set demo = null
    // Trigger wave 2.
    call TimerStart(udg_timer_colossal, 0.1, false, null)
    call FF_E2E_After(1.0, function FF_E2E_KcStep8Wave2)
endfunction

function FF_E2E_KcStep6Depleted takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_deplete,rem=" + I2S(udg_KOTH_Gold_Remaining) + ",hill_type=" + I2S(GetUnitTypeId(udg_KOTH_Hill)))
    // Clean up KOTH probe footmen before Colossals.
    call RemoveUnit(FF_E2E_kcP0Foo)
    call RemoveUnit(FF_E2E_kcP1Foo)
    call RemoveUnit(FF_E2E_kcP3Foo)
    set FF_E2E_kcP0Foo = null
    set FF_E2E_kcP1Foo = null
    set FF_E2E_kcP3Foo = null
    // Record Pub wave 1 title before triggering wave 1.
    call FF_E2E_Row("colo_init,on=" + FF_E2E_Bool(udg_colossal_on) + ",max=" + I2S(udg_colossal_max_wave) + ",wave=" + I2S(udg_colossal_wave) + ",title=" + FFColo_TimerTitle())
    call TimerStart(udg_timer_colossal, 0.1, false, null)
    call FF_E2E_After(1.0, function FF_E2E_KcStep7Wave1Drops)
endfunction

function FF_E2E_KcStep5Tier3NeutralCheck takes nothing returns nothing
    local integer g0Now = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_t3_neutral,lvl=" + I2S(udg_KOTH_Level) + ",owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_KOTH_Hill))) + ",akoh=" + I2S(GetUnitAbilityLevel(udg_KOTH_Hill, 'AKOH')) + ",idle_dg=" + I2S(g0Now - FF_E2E_kcGold0))
    // Re-capture at level 4 and deplete remaining gold on next 3s tick.
    call UnitDamageTarget(FF_E2E_kcKiller1, udg_KOTH_Hill, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set udg_KOTH_Gold_Remaining = 12
    call FF_E2E_After(3.5, function FF_E2E_KcStep6Depleted)
endfunction

function FF_E2E_KcStep5Tier3NeutralWait takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    set FF_E2E_kcGold0 = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    // Wait 3.5s (> 3s income tick) to verify income paused during tier transition while neutral.
    call FF_E2E_After(3.5, function FF_E2E_KcStep5Tier3NeutralCheck)
endfunction

function FF_E2E_KcStep5Tier2Captured takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_t2_cap,owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_KOTH_Hill))) + ",akoh=" + I2S(GetUnitAbilityLevel(udg_KOTH_Hill, 'AKOH')) + ",p0_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP0Foo) * 100.0)) + ",p3_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP3Foo) * 100.0)))
    // Escalate to Third Hill while Team 1 holds the hill: neutral transition must pause income.
    call TimerStart(udg_KOTH_Third_Hill_Timer, 0.1, false, null)
    call FF_E2E_After(0.5, function FF_E2E_KcStep5Tier3NeutralWait)
endfunction

function FF_E2E_KcStep4Tier2 takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_t2,lvl=" + I2S(udg_KOTH_Level) + ",hp=" + I2S(R2I(GetUnitState(udg_KOTH_Hill, UNIT_STATE_MAX_LIFE))) + ",rew=" + I2S(udg_KOTH_Gold_Rewarded) + ",bounty=" + I2S(udg_KOTH_Gold_Bounty))
    // Team 1 captures Tier 2 hill -> AKOH Lv3 (-2 armor on Team 1 only).
    call UnitDamageTarget(FF_E2E_kcKiller1, udg_KOTH_Hill, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    call FF_E2E_After(3.5, function FF_E2E_KcStep5Tier2Captured)
endfunction

function FF_E2E_KcStep3ResetCheck takes nothing returns nothing
    local integer g0Now = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_reset,owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_KOTH_Hill))) + ",akoh=" + I2S(GetUnitAbilityLevel(udg_KOTH_Hill, 'AKOH')) + ",reset_g=" + I2S(udg_KOTH_Team_Gold_Earned_Reset[1]) + ",p0_bkoh=" + I2S(GetUnitAbilityLevel(FF_E2E_kcP0Foo, 'BKOH')) + ",p0_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP0Foo) * 100.0)) + ",idle_dg=" + I2S(g0Now - FF_E2E_kcGold0))
    // Fast-forward Second Hill escalation.
    call TimerStart(udg_KOTH_Second_Hill_Timer, 0.1, false, null)
    call FF_E2E_After(0.5, function FF_E2E_KcStep4Tier2)
endfunction

function FF_E2E_KcStep3ResetPauseWait takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    set FF_E2E_kcGold0 = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    // Wait 3.5s more to verify income stopped while neutral and BKOH aura cleared.
    call FF_E2E_After(3.5, function FF_E2E_KcStep3ResetCheck)
endfunction

function FF_E2E_KcStep2TkCheck takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_tk,p0_stop=" + FF_E2E_Bool(not FF_E2E_kcP0Hit) + ",p1_stop=" + FF_E2E_Bool(not FF_E2E_kcP1Hit) + ",p3_atk=" + FF_E2E_Bool(FF_E2E_kcP3Hit))
    call RemoveUnit(FF_E2E_kcP0Atk)
    call RemoveUnit(FF_E2E_kcP1Atk)
    call RemoveUnit(FF_E2E_kcP3Atk)
    set FF_E2E_kcP0Atk = null
    set FF_E2E_kcP1Atk = null
    set FF_E2E_kcP3Atk = null
    // Fast-forward 300g per-capture reset cap.
    set udg_KOTH_Team_Gold_Earned_Reset[1] = 294
    call FF_E2E_After(3.5, function FF_E2E_KcStep3ResetPauseWait)
endfunction

function FF_E2E_KcStep2AfterInvul takes nothing returns nothing
    local integer g0Delta = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD) - FF_E2E_kcGold0
    local integer g1Delta = GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD) - FF_E2E_kcGold1
    local real postInvulDmg = 0.0
    local real hx = GetUnitX(udg_KOTH_Hill)
    local real hy = GetUnitY(udg_KOTH_Hill)
    call DestroyTimer(GetExpiredTimer())
    // Verify invulnerability expired after 3s (real damage now lands).
    set FF_E2E_kcLastDmg = 0.0
    call UnitDamageTarget(FF_E2E_kcKiller2, udg_KOTH_Hill, 10.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set postInvulDmg = FF_E2E_kcLastDmg
    // Verify real AKOH/BKOH aura: Team 1 (p0, p1) has BKOH and armor 2 -> 1; Team 2 (p3) has BKOH=0 and armor 2.
    call FF_E2E_Row("koth_aura,p0_bkoh=" + I2S(GetUnitAbilityLevel(FF_E2E_kcP0Foo, 'BKOH')) + ",p0_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP0Foo) * 100.0)) + ",p1_bkoh=" + I2S(GetUnitAbilityLevel(FF_E2E_kcP1Foo, 'BKOH')) + ",p1_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP1Foo) * 100.0)) + ",p3_bkoh=" + I2S(GetUnitAbilityLevel(FF_E2E_kcP3Foo, 'BKOH')) + ",p3_arm=" + I2S(R2I(BlzGetUnitArmor(FF_E2E_kcP3Foo) * 100.0)))
    call FF_E2E_Row("koth_income,dg0=" + I2S(g0Delta) + ",dg1=" + I2S(g1Delta) + ",reset_g=" + I2S(udg_KOTH_Team_Gold_Earned_Reset[1]) + ",post_invul_dmg=" + I2S(R2I(postInvulDmg)))
    // Verify anti-TK live: spawn ranged archers around hill; owner & ally are stopped (0 hits), enemy damages hill!
    set FF_E2E_kcP0Hit = false
    set FF_E2E_kcP1Hit = false
    set FF_E2E_kcP3Hit = false
    set FF_E2E_kcP0Atk = CreateUnit(Player(0), 'earc', hx + 350.0, hy, 180.0)
    set FF_E2E_kcP1Atk = CreateUnit(Player(1), 'earc', hx + 350.0, hy + 120.0, 180.0)
    set FF_E2E_kcP3Atk = CreateUnit(Player(3), 'earc', hx - 350.0, hy, 0.0)
    call IssueTargetOrder(FF_E2E_kcP0Atk, "attack", udg_KOTH_Hill)
    call IssueTargetOrder(FF_E2E_kcP1Atk, "attack", udg_KOTH_Hill)
    call IssueTargetOrder(FF_E2E_kcP3Atk, "attack", udg_KOTH_Hill)
    call FF_E2E_After(2.0, function FF_E2E_KcStep2TkCheck)
endfunction

function FF_E2E_KcStep1Neutral takes nothing returns nothing
    local real invulDmg = 0.0
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("koth_neutral,exists=" + FF_E2E_Bool(udg_KOTH_Hill != null) + ",owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_KOTH_Hill))) + ",akoh=" + I2S(GetUnitAbilityLevel(udg_KOTH_Hill, 'AKOH')))
    // Team 1 captures hill.
    set FF_E2E_kcGold0 = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set FF_E2E_kcGold1 = GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD)
    call UnitDamageTarget(FF_E2E_kcKiller1, udg_KOTH_Hill, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    // Snapshot gold right after capture (so income check excludes capture bounty).
    set FF_E2E_kcGold0 = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set FF_E2E_kcGold1 = GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD)
    // Verify 3s capture invulnerability blocks damage immediately.
    set FF_E2E_kcLastDmg = 0.0
    call UnitDamageTarget(FF_E2E_kcKiller2, udg_KOTH_Hill, 100.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set invulDmg = FF_E2E_kcLastDmg
    call FF_E2E_Row("koth_cap,owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_KOTH_Hill))) + ",team=" + I2S(udg_KOTH_Team_Number) + ",akoh=" + I2S(GetUnitAbilityLevel(udg_KOTH_Hill, 'AKOH')) + ",invul_dmg=" + I2S(R2I(invulDmg)))
    // Wait 3.5s for 3s invulnerability to expire, AKOH aura to tick, and first 3s income tick.
    call FF_E2E_After(3.5, function FF_E2E_KcStep2AfterInvul)
endfunction

function FF_E2E_KcStart takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Ok()
    set FF_E2E_kcDmgTrig = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(FF_E2E_kcDmgTrig, EVENT_PLAYER_UNIT_DAMAGED)
    call TriggerAddCondition(FF_E2E_kcDmgTrig, Condition(function FF_E2E_KcOnDmg))

    set FF_E2E_kcP0Foo = CreateUnit(Player(0), 'hfoo', 200.0, 0.0, 0.0)
    set FF_E2E_kcP1Foo = CreateUnit(Player(1), 'hfoo', 200.0, 150.0, 0.0)
    set FF_E2E_kcP3Foo = CreateUnit(Player(3), 'hfoo', -200.0, 0.0, 0.0)
    set FF_E2E_kcKiller1 = CreateUnit(Player(0), 'hfoo', 450.0, 0.0, 0.0)
    set FF_E2E_kcKiller2 = CreateUnit(Player(3), 'hfoo', -450.0, 0.0, 0.0)
    call PauseUnit(FF_E2E_kcP0Foo, true)
    call PauseUnit(FF_E2E_kcP1Foo, true)
    call PauseUnit(FF_E2E_kcP3Foo, true)
    call PauseUnit(FF_E2E_kcKiller1, true)
    call PauseUnit(FF_E2E_kcKiller2, true)

    // Fast-forward KOTH setup timer (default 260s).
    call TimerStart(udg_KOTH_Setup_Timer, 0.1, false, null)
    call FF_E2E_After(0.6, function FF_E2E_KcStep1Neutral)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("koth_colossals")
    call FF_E2E_After(3.0, function FF_E2E_KcStart)
endfunction
