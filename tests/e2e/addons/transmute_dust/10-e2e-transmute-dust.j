// e2e scenario "transmute_dust": verifies Dust of Appearance ('dust' / 'AItb') vs Phase Shift ('Apsh')
// dodging Transmute ('ANtm') on a Huntress ('esen') in real Warcraft III 3.0.
//   case 1: control — no dust, manual Phase Shift mid-flight -> Huntress survives (dodged)
//   case 2: dusted before cast, manual Phase Shift mid-flight -> Huntress dies to Transmute
//   case 3: dusted after Transmute cast (in flight), before manual Phase Shift -> Huntress still dodges and survives
//   case 4: dusted before cast, autocast Phase Shift on -> Huntress dies to Transmute

globals
    unit FF_E2E_tdHero = null
    unit FF_E2E_tdTarget = null
    integer FF_E2E_tdCase = 0
    integer FF_E2E_tdHitsBefore = 0
    boolean FF_E2E_tdCastFired = false
    boolean FF_E2E_tdPsOrder = false
    boolean FF_E2E_tdPsFired = false
    boolean FF_E2E_tdDustBefore = false
    boolean FF_E2E_tdDustAtPs = false
    code FF_E2E_tdNext = null
endglobals

function FF_E2E_TdCleanup takes nothing returns nothing
    if FF_E2E_tdTarget != null then
        call RemoveUnit(FF_E2E_tdTarget)
        set FF_E2E_tdTarget = null
    endif
    if FF_E2E_tdHero != null then
        call RemoveUnit(FF_E2E_tdHero)
        set FF_E2E_tdHero = null
    endif
endfunction

function FF_E2E_TdSpawnHero takes nothing returns nothing
    set FF_E2E_tdHero = CreateUnit(Player(0), 'N01C', 0.0, -256.0, 0.0)
    set udg_herO[1] = FF_E2E_tdHero
    call SetUnitInvulnerable(FF_E2E_tdHero, true)
    call SetHeroLevel(FF_E2E_tdHero, 6, false)
    call SelectHeroSkill(FF_E2E_tdHero, 'ANtm')
    call BlzSetUnitMaxMana(FF_E2E_tdHero, 10000)
    call SetUnitState(FF_E2E_tdHero, UNIT_STATE_MANA, 10000.0)
    call IssueImmediateOrder(FF_E2E_tdHero, "holdposition")
endfunction

function FF_E2E_TdUseDust takes nothing returns nothing
    local item d = UnitAddItemById(FF_E2E_tdHero, 'dust')
    call UnitUseItem(FF_E2E_tdHero, d)
    call RemoveItem(d)
    set d = null
endfunction

function FF_E2E_TdSpawnHuntress takes boolean autocast returns nothing
    set FF_E2E_tdTarget = CreateUnit(Player(3), 'esen', 350.0, -256.0, 180.0)
    call IssueImmediateOrder(FF_E2E_tdTarget, "holdposition")
    if autocast then
        call IssueImmediateOrder(FF_E2E_tdTarget, "phaseshifton")
    else
        call IssueImmediateOrder(FF_E2E_tdTarget, "phaseshiftoff")
    endif
endfunction

function FF_E2E_TdRecordAndNext takes nothing returns nothing
    local boolean alive = FF_E2E_tdTarget != null and GetWidgetLife(FF_E2E_tdTarget) > 0.405
    local integer hitsDelta = FF_st_tmHits[1] - FF_E2E_tdHitsBefore
    call FF_E2E_Row("td,case=" + I2S(FF_E2E_tdCase) + ",cast=" + FF_E2E_Bool(FF_E2E_tdCastFired) + ",dust_pre=" + FF_E2E_Bool(FF_E2E_tdDustBefore) + ",dust_ps=" + FF_E2E_Bool(FF_E2E_tdDustAtPs) + ",ps_order=" + FF_E2E_Bool(FF_E2E_tdPsOrder) + ",ps_fired=" + FF_E2E_Bool(FF_E2E_tdPsFired) + ",alive=" + FF_E2E_Bool(alive) + ",hits_delta=" + I2S(hitsDelta))
    call FF_E2E_TdCleanup()
    call FF_E2E_After(0.5, FF_E2E_tdNext)
endfunction

function FF_E2E_TdDoPhaseShift takes nothing returns nothing
    if FF_E2E_tdTarget != null and GetWidgetLife(FF_E2E_tdTarget) > 0.405 then
        set FF_E2E_tdDustAtPs = GetUnitAbilityLevel(FF_E2E_tdTarget, 'Bdet') > 0
        set FF_E2E_tdPsOrder = IssueImmediateOrder(FF_E2E_tdTarget, "phaseshift")
    endif
endfunction

function FF_E2E_TdOnSpell takes nothing returns nothing
    local integer id = GetSpellAbilityId()
    if GetTriggerUnit() == FF_E2E_tdHero and id == 'ANtm' then
        set FF_E2E_tdCastFired = true
        if FF_E2E_tdCase == 1 or FF_E2E_tdCase == 2 then
            call FF_E2E_After(0.35, function FF_E2E_TdDoPhaseShift)
        elseif FF_E2E_tdCase == 3 then
            call FF_E2E_TdUseDust()
            call FF_E2E_After(0.35, function FF_E2E_TdDoPhaseShift)
        endif
    elseif GetTriggerUnit() == FF_E2E_tdTarget and id == 'Apsh' then
        set FF_E2E_tdPsFired = true
        set FF_E2E_tdDustAtPs = GetUnitAbilityLevel(FF_E2E_tdTarget, 'Bdet') > 0
    endif
endfunction

function FF_E2E_TdOnCast takes nothing returns nothing
    if GetTriggerUnit() == FF_E2E_tdTarget and GetSpellAbilityId() == 'Apsh' then
        set FF_E2E_tdPsFired = true
        set FF_E2E_tdDustAtPs = GetUnitAbilityLevel(FF_E2E_tdTarget, 'Bdet') > 0
    endif
endfunction

function FF_E2E_TdCast takes nothing returns nothing
    set FF_E2E_tdDustBefore = GetUnitAbilityLevel(FF_E2E_tdTarget, 'Bdet') > 0
    call IssueTargetOrder(FF_E2E_tdHero, "transmute", FF_E2E_tdTarget)
    call FF_E2E_After(3.0, function FF_E2E_TdRecordAndNext)
endfunction

function FF_E2E_TdBeginCase takes integer n, boolean autocast, code next returns nothing
    call FF_E2E_TdCleanup()
    set FF_E2E_tdCase = n
    set FF_E2E_tdHitsBefore = FF_st_tmHits[1]
    set FF_E2E_tdCastFired = false
    set FF_E2E_tdPsOrder = false
    set FF_E2E_tdPsFired = false
    set FF_E2E_tdDustBefore = false
    set FF_E2E_tdDustAtPs = false
    set FF_E2E_tdNext = next
    call FF_E2E_TdSpawnHero()
    call FF_E2E_TdSpawnHuntress(autocast)
endfunction

function FF_E2E_TdFinish takes nothing returns nothing
    call FF_E2E_TdCleanup()
    call FF_E2E_Done()
endfunction

function FF_E2E_TdCase4 takes nothing returns nothing
    call FF_E2E_TdBeginCase(4, true, function FF_E2E_TdFinish)
    call FF_E2E_TdUseDust()
    call FF_E2E_After(0.4, function FF_E2E_TdCast)
endfunction

function FF_E2E_TdCase3 takes nothing returns nothing
    call FF_E2E_TdBeginCase(3, false, function FF_E2E_TdCase4)
    call FF_E2E_After(0.3, function FF_E2E_TdCast)
endfunction

function FF_E2E_TdCase2 takes nothing returns nothing
    call FF_E2E_TdBeginCase(2, false, function FF_E2E_TdCase3)
    call FF_E2E_TdUseDust()
    call FF_E2E_After(0.4, function FF_E2E_TdCast)
endfunction

function FF_E2E_TdCase1 takes nothing returns nothing
    call FF_E2E_TdBeginCase(1, false, function FF_E2E_TdCase2)
    call FF_E2E_After(0.3, function FF_E2E_TdCast)
endfunction

function FF_E2E_TdStart takes nothing returns nothing
    call FF_E2E_Ok()
    // Keep daytime so Huntress Shadowmeld ('Ashm') does not interfere with visibility.
    call SetFloatGameState(GAME_STATE_TIME_OF_DAY, 12.0)
    call SuspendTimeOfDay(true)
    call FF_E2E_After(0.5, function FF_E2E_TdCase1)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    local trigger t = CreateTrigger()
    call FF_E2E_Begin("transmute_dust")
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddAction(t, function FF_E2E_TdOnSpell)
    set t = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_SPELL_CAST)
    call TriggerAddAction(t, function FF_E2E_TdOnCast)
    set t = null
    call FF_E2E_After(3.0, function FF_E2E_TdStart)
endfunction
