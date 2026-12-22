// e2e scenario "hero_lifecycle": real WC3 3.0 verification of -zoom (single slider, chat clamping, FARZ),
// req: REQ-HERO-002 REQ-HERO-004 REQ-HERO-005
// -swap, AR/SD repick guards, level-scaled revive handicaps + live WC3 revive + autorevive,
// hero bounty scaling on SetHeroLevel, and per-team creep caps with gold refund via real Creep Shop n00R.

globals
    unit FF_E2E_hlH1 = null
    unit FF_E2E_hlH2 = null
    unit FF_E2E_hlEnemy = null
    unit FF_E2E_hlShop = null
    unit FF_E2E_hlShopC = null
    unit FF_E2E_hlShop2 = null
    unit FF_E2E_hlTurt1 = null
    unit FF_E2E_hlTurt2 = null
    real FF_E2E_hlRevStart = 0.0
    boolean FF_E2E_hlRevDone = false
    integer FF_E2E_hlRevMs = 0
    boolean FF_E2E_hlAutoStarted = false
    integer FF_E2E_hlCapGoldBefore = 0
    trigger FF_E2E_hlRevStartTrig = null
    trigger FF_E2E_hlRevFinTrig = null
endglobals

function FF_E2E_HlOnRevStart takes nothing returns nothing
    if GetRevivingUnit() == FF_E2E_hlH1 then
        set FF_E2E_hlAutoStarted = true
    endif
endfunction

function FF_E2E_HlOnRevFin takes nothing returns nothing
    if GetRevivingUnit() == FF_E2E_hlH1 and not FF_E2E_hlRevDone then
        set FF_E2E_hlRevDone = true
        set FF_E2E_hlRevMs = R2I((TimerGetElapsed(FF_gameTimer) - FF_E2E_hlRevStart) * 1000.0)
    endif
endfunction

function FF_E2E_HlCountType takes player p, integer rawId returns integer
    local group g = CreateGroup()
    local unit u
    local integer n = 0
    call GroupEnumUnitsOfPlayer(g, p, null)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        if IsUnitAliveBJ(u) and GetUnitTypeId(u) == rawId then
            set n = n + 1
        endif
    endloop
    call DestroyGroup(g)
    set g = null
    set u = null
    return n
endfunction

function FF_E2E_HlFindAlive takes player p, integer rawId returns unit
    local group g = CreateGroup()
    local unit u
    local unit found = null
    call GroupEnumUnitsOfPlayer(g, p, null)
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

function FF_E2E_HlStep9Finish takes nothing returns nothing
    local integer cntAfterKill = 0
    call DestroyTimer(GetExpiredTimer())
    set cntAfterKill = FF_E2E_HlCountType(Player(0), 'n00Q') + FF_E2E_HlCountType(Player(1), 'n00Q')
    call FF_E2E_Row("creep_replace,team1_cnt=" + I2S(cntAfterKill))
    call FF_E2E_Done()
endfunction

function FF_E2E_HlStep8bCreepCount takes nothing returns nothing
    local integer gAfter = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    local integer cntTeam1 = FF_E2E_HlCountType(Player(0), 'n00Q') + FF_E2E_HlCountType(Player(1), 'n00Q')
    local integer cntTeam2 = FF_E2E_HlCountType(Player(3), 'n00Q')
    local unit t1 = null
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("creep_cap,t1_cnt=" + I2S(cntTeam1) + ",net_spent=" + I2S(FF_E2E_hlCapGoldBefore - gAfter) + ",t2_cnt=" + I2S(cntTeam2))
    // Kill one Team 1 Turtle -> Team 1 can now buy a replacement from fresh shopC.
    set t1 = FF_E2E_HlFindAlive(Player(0), 'n00Q')
    if t1 != null then
        call UnitDamageTarget(FF_E2E_hlEnemy, t1, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    endif
    set t1 = null
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 10000)
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_hlShopC, 'n00Q')
    call FF_E2E_After(0.5, function FF_E2E_HlStep9Finish)
endfunction

function FF_E2E_HlStep8CreepOverflow takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    // Team 1 already has 2 Turtles (1 owned by Player(0) + 1 owned by ally Player(1), cap = 2).
    // Buying a 3rd from Team 1's real placed n00R must be removed & refunded 400g (net 0).
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 10000)
    set FF_E2E_hlCapGoldBefore = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_hlShop, 'n00Q')
    // Enemy (Player 3) buys from Team 2's real placed Creep Shop and is unaffected by Team 1's cap.
    call SetPlayerState(Player(3), PLAYER_STATE_RESOURCE_GOLD, 10000)
    call IssueNeutralImmediateOrderById(Player(3), FF_E2E_hlShop2, 'n00Q')
    // Wait 0.5s so RemoveUnit from Trig_limit_amount_of_creeps has flushed from GroupEnumUnitsOfPlayer.
    call FF_E2E_After(0.5, function FF_E2E_HlStep8bCreepCount)
endfunction

function FF_E2E_HlStep6CreepSetup takes nothing returns nothing
    local unit p0Patron
    local unit p3Patron
    local unit pre1
    local unit pre2
    local real sx
    local real sy
    call DestroyTimer(GetExpiredTimer())
    // Pre-seed Team 1 with 2 Turtles across allies (Player(0) + Player(1)) so Team 1 is at cap=2
    // before Player(0) buys the 3rd from Team 1's real placed n00R (overflow -> removed + 400g refund),
    // then kills 1 and buys a replacement from fresh shopC.
    set pre1 = CreateUnit(Player(0), 'n00Q', -2400.0, 2200.0, 0.0)
    set pre2 = CreateUnit(Player(1), 'n00Q', -2400.0, 2050.0, 0.0)
    call PauseUnit(pre1, true)
    call PauseUnit(pre2, true)
    set pre1 = null
    set pre2 = null
    set FF_E2E_hlShop = FF_E2E_Nearest(Player(PLAYER_NEUTRAL_PASSIVE), 'n00R', -3264.0, 3008.0)
    set sx = GetUnitX(FF_E2E_hlShop)
    set sy = GetUnitY(FF_E2E_hlShop)
    set FF_E2E_hlShopC = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), 'n00R', sx + 64.0, sy - 128.0, 270.0)
    set FF_E2E_hlShop2 = FF_E2E_Nearest(Player(PLAYER_NEUTRAL_PASSIVE), 'n00R', 3264.0, 3008.0)
    set p0Patron = CreateUnit(Player(0), 'H005', sx + 140.0, sy - 140.0, 0.0)
    set p3Patron = CreateUnit(Player(3), 'H005', GetUnitX(FF_E2E_hlShop2) - 110.0, GetUnitY(FF_E2E_hlShop2) - 110.0, 0.0)
    call PauseUnit(p0Patron, true)
    call PauseUnit(p3Patron, true)
    set p0Patron = null
    set p3Patron = null
    // Wait 2.0s for n00R patron detection auras.
    call FF_E2E_After(2.0, function FF_E2E_HlStep8CreepOverflow)
endfunction

function FF_E2E_HlStep5Lv1Revived takes nothing returns nothing
    local integer h10 = 0
    local integer h18 = 0
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("revive_lv1,auto_started=" + FF_E2E_Bool(FF_E2E_hlAutoStarted) + ",done=" + FF_E2E_Bool(FF_E2E_hlRevDone) + ",ms=" + I2S(FF_E2E_hlRevMs) + ",alive=" + FF_E2E_Bool(IsUnitAliveBJ(FF_E2E_hlH1)))
    // Level revived hero to 10 -> kill -> verify 50% handicap.
    call SetHeroLevel(FF_E2E_hlH1, 10, false)
    call UnitDamageTarget(FF_E2E_hlEnemy, FF_E2E_hlH1, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set h10 = R2I(GetPlayerHandicapReviveTime(Player(0)) * 100.0)
    call ReviveHero(FF_E2E_hlH1, -2400.0, 2200.0, false)
    // Level to 18 -> kill -> verify 110% handicap.
    call SetHeroLevel(FF_E2E_hlH1, 18, false)
    call UnitDamageTarget(FF_E2E_hlEnemy, FF_E2E_hlH1, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set h18 = R2I(GetPlayerHandicapReviveTime(Player(0)) * 100.0)
    call FF_E2E_Row("revive_brackets,h10=" + I2S(h10) + ",h18=" + I2S(h18))
    call FF_E2E_After(0.5, function FF_E2E_HlStep6CreepSetup)
endfunction

function FF_E2E_HlStep4BountyAndRevive takes nothing returns nothing
    local unit std = CreateUnit(Player(0), 'H005', -2200.0, 2200.0, 0.0)
    local unit hi = CreateUnit(Player(0), 'H00T', -2200.0, 2050.0, 0.0)
    local integer b10 = 0
    local integer b18 = 0
    local integer bHi10 = 0
    local integer h1 = 0
    call DestroyTimer(GetExpiredTimer())
    call SetHeroLevel(std, 10, false)
    set b10 = BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE)
    call SetHeroLevel(std, 18, false)
    set b18 = BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE)
    call SetHeroLevel(hi, 10, false)
    set bHi10 = BlzGetUnitIntegerField(hi, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE)
    call FF_E2E_Row("bounty,std10=" + I2S(b10) + ",std18=" + I2S(b18) + ",hi10=" + I2S(bHi10) + ",dice=" + I2S(BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE)))
    call RemoveUnit(std)
    call RemoveUnit(hi)
    set std = null
    set hi = null

    // Live Lv1 death & autorevive: kill Lv1 hero -> handicap 10%; Trig_autorevive triggers at 10s
    // and completes real WC3 revival within ~15-17s total.
    set FF_E2E_hlH1 = udg_herO[1]
    set FF_E2E_hlAutoStarted = false
    set FF_E2E_hlRevDone = false
    set FF_E2E_hlRevMs = -1
    set FF_E2E_hlRevStart = TimerGetElapsed(FF_gameTimer)
    call UnitDamageTarget(FF_E2E_hlEnemy, FF_E2E_hlH1, 50000.0, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
    set h1 = R2I(GetPlayerHandicapReviveTime(Player(0)) * 100.0)
    call FF_E2E_Row("revive_lv1_start,h1=" + I2S(h1))
    call FF_E2E_After(18.0, function FF_E2E_HlStep5Lv1Revived)
endfunction

function FF_E2E_HlStep3SwapAndRepick takes nothing returns nothing
    local unit h1
    local unit h2
    local integer origId = 0
    local integer newId = 0
    local boolean swapReadyBefore = false
    local boolean swapReadyAfter = false
    local boolean repickDeniedNoItem = false
    local boolean repickOk = false
    local item tp = null
    call DestroyTimer(GetExpiredTimer())
    // Give Player(0) and Player(1) real heroes via HeroPick_Grant so starting items & udg_herO are set.
    if udg_herO[1] == null then
        call HeroPick_Grant(1, 'H005')
    endif
    if udg_herO[2] == null then
        call HeroPick_Grant(2, 'O003')
    endif
    set h1 = udg_herO[1]
    set h2 = udg_herO[2]
    // Test AR -repick rules (enable AR mode flag + repick trigger temporarily to exercise Repick_HasStartItems & HeroPick_DrawOther).
    set udg_selected_mode = 1
    set origId = GetUnitTypeId(h1)
    set tp = GetItemOfTypeFromUnitBJ(h1, 'stwp')
    if tp != null then
        call RemoveItem(tp)
    endif
    set repickDeniedNoItem = not Repick_HasStartItems(h1)
    call UnitAddItemById(h1, 'stwp')
    set repickOk = Repick_HasStartItems(h1)
    call Repick_Do(1)
    set newId = GetUnitTypeId(udg_herO[1])
    call FF_E2E_Row("repick,no_item_denied=" + FF_E2E_Bool(repickDeniedNoItem) + ",has_items=" + FF_E2E_Bool(repickOk) + ",diff_hero=" + FF_E2E_Bool(newId != 0 and newId != origId) + ",flag=" + FF_E2E_Bool(udg_repicked[1]))
    set tp = null

    // Test -swap between Player(0) and Player(1).
    set h1 = udg_herO[1]
    set h2 = udg_herO[2]
    set swapReadyBefore = Swap_Ready(1) and Swap_Ready(2)
    call Swap_Do(1, 2)
    set swapReadyAfter = Swap_Ready(1) or Swap_Ready(2)
    call FF_E2E_Row("swap,ready_before=" + FF_E2E_Bool(swapReadyBefore) + ",swapped_h=" + FF_E2E_Bool(udg_herO[1] == h2 and udg_herO[2] == h1) + ",owners=" + FF_E2E_Bool(GetOwningPlayer(h2) == Player(0) and GetOwningPlayer(h1) == Player(1)) + ",ready_after=" + FF_E2E_Bool(swapReadyAfter))
    set h1 = null
    set h2 = null
    call FF_E2E_After(0.5, function FF_E2E_HlStep4BountyAndRevive)
endfunction

function FF_E2E_HlStep2ZoomHigh takes nothing returns nothing
    call FF_E2E_Row("zoom_high,dist=" + I2S(R2I(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE))) + ",farz=" + I2S(R2I(GetCameraField(CAMERA_FIELD_FARZ))))
    call FF_E2E_After(0.5, function FF_E2E_HlStep3SwapAndRepick)
endfunction

function FF_E2E_HlStep1ZoomLow takes nothing returns nothing
    call FF_E2E_Row("zoom_low,dist=" + I2S(R2I(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE))))
    call FF_E2E_WaitChat("-zoom 9999", function FF_E2E_HlStep2ZoomHigh)
endfunction

function FF_E2E_HlStep0Zoom2500 takes nothing returns nothing
    call FF_E2E_Row("zoom_2500,dist=" + I2S(R2I(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE))) + ",farz=" + I2S(R2I(GetCameraField(CAMERA_FIELD_FARZ))) + ",slider=" + FF_E2E_Bool(zoom__slider != null))
    call FF_E2E_WaitChat("-z 500", function FF_E2E_HlStep1ZoomLow)
endfunction

function FF_E2E_HlStart takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Ok()
    set FF_E2E_hlRevStartTrig = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(FF_E2E_hlRevStartTrig, EVENT_PLAYER_HERO_REVIVE_START)
    call TriggerAddAction(FF_E2E_hlRevStartTrig, function FF_E2E_HlOnRevStart)
    set FF_E2E_hlRevFinTrig = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(FF_E2E_hlRevFinTrig, EVENT_PLAYER_HERO_REVIVE_FINISH)
    call TriggerAddAction(FF_E2E_hlRevFinTrig, function FF_E2E_HlOnRevFin)
    set FF_E2E_hlEnemy = CreateUnit(Player(3), 'hfoo', 0.0, 0.0, 0.0)
    call PauseUnit(FF_E2E_hlEnemy, true)
    call FF_E2E_WaitChat("-z 2500", function FF_E2E_HlStep0Zoom2500)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("hero_lifecycle")
    call FF_E2E_After(3.0, function FF_E2E_HlStart)
endfunction
