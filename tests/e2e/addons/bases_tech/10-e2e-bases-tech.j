// e2e scenario "bases_tech": real WC3 3.0 verification of base tech delays, T1-T3 upgrades,
// req: REQ-BASE-001 REQ-BASE-002
// race-switching, troop spawns, and Overdrive (R00F unlock -> R009 research -> A082 cast -> upgrade persistence).

globals
    unit FF_E2E_btShop = null
    integer FF_E2E_btGold = 0
    integer FF_E2E_btSpawnCount = 0
endglobals

function FF_E2E_BtFindShop takes nothing returns unit
    local group g = CreateGroup()
    local unit u
    local unit found = null
    call GroupEnumUnitsOfPlayer(g, Player(0), null)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        if GetUnitTypeId(u) == 'n003' then
            set found = u
            exitwhen true
        endif
    endloop
    call DestroyGroup(g)
    set g = null
    set u = null
    return found
endfunction

function FF_E2E_BtCountTroops takes player p, integer rawId returns integer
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

function FF_E2E_BtClearTroops takes player p, integer rawId returns nothing
    local group g = CreateGroup()
    local unit u
    call GroupEnumUnitsOfPlayer(g, p, null)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        if GetUnitTypeId(u) == rawId then
            call RemoveUnit(u)
        endif
    endloop
    call DestroyGroup(g)
    set g = null
    set u = null
endfunction

function FF_E2E_BtStep9Finish takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("od_upgrade,base=" + FF_us_Id2S(GetUnitTypeId(udg_base[1])) + ",has_a082=" + FF_E2E_Bool(GetUnitAbilityLevel(udg_base[1], 'A082') > 0))
    call FF_E2E_Done()
endfunction

function FF_E2E_BtStep8OdSpawns takes nothing returns nothing
    local integer spawned = FF_E2E_BtCountTroops(Player(0), 'e00H')
    local boolean okT4 = false
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("od_cast,n1=" + I2S(udg_number_of_spawned_units[1]) + ",n2=" + I2S(udg_number_of_spawned_units[2]) + ",n4=" + I2S(udg_number_of_spawned_units[4]) + ",spawned=" + I2S(spawned))
    // Upgrade base from NE T3 switch ('h028') to NE T4 ('h00L', 4000g, 5s) while Overdrive is researched;
    // verify A082 persists on the upgraded base.
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set okT4 = IssueImmediateOrderById(udg_base[1], 'h00L')
    call FF_E2E_Row("t4_order,ok=" + FF_E2E_Bool(okT4))
    call FF_E2E_After(6.0, function FF_E2E_BtStep9Finish)
endfunction

function FF_E2E_BtStep7bOdCast takes nothing returns nothing
    local boolean castOk = false
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("od_research,ok=1,spent=" + I2S(FF_E2E_btSpawnCount) + ",p1_a082=" + FF_E2E_Bool(GetUnitAbilityLevel(udg_base[1], 'A082') > 0) + ",p2_a082=" + FF_E2E_Bool(GetUnitAbilityLevel(udg_base[2], 'A082') > 0) + ",p4_a082=" + FF_E2E_Bool(GetUnitAbilityLevel(udg_base[4], 'A082') > 0))
    call FF_E2E_BtClearTroops(Player(0), 'e00H')
    set castOk = IssueImmediateOrder(udg_base[1], "stomp")
    call FF_E2E_Row("od_order,ok=" + FF_E2E_Bool(castOk))
    // Wait 7.0s (one 6.25s cycle of 'e00H' spawns -> should spawn 2 under Overdrive).
    call FF_E2E_After(7.0, function FF_E2E_BtStep8OdSpawns)
endfunction

function FF_E2E_BtStep7Overdrive takes nothing returns nothing
    local boolean resOk = false
    local integer spent = 0
    call DestroyTimer(GetExpiredTimer())
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set FF_E2E_btGold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set resOk = IssueImmediateOrderById(FF_E2E_btShop, 'R009')
    set spent = FF_E2E_btGold - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set FF_E2E_btSpawnCount = spent
    if not resOk then
        call FF_E2E_Row("od_research,ok=0,spent=" + I2S(spent) + ",p1_a082=0,p2_a082=0,p4_a082=0")
        call FF_E2E_Done()
        return
    endif
    // WC3 clamps gtib=0 research time to ~1.0s; wait 2.0s for EVENT_PLAYER_UNIT_RESEARCH_FINISH -> Trig_Upgrades_level.
    call FF_E2E_After(2.0, function FF_E2E_BtStep7bOdCast)
endfunction

function FF_E2E_BtStep6SwitchSpawn takes nothing returns nothing
    local integer n = FF_E2E_BtCountTroops(Player(0), 'e00H')
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("switch_spawn,base=" + FF_us_Id2S(GetUnitTypeId(udg_base[1])) + ",e00H=" + I2S(n))
    // Transition out of pre-mass (where udg_number_of_spawned_units is 2) via real Trig_Mass_START -> 1,
    // and unlock Overdrive (normally at 7:00 via Trig_Overdrive_Actions -> grants 'R00F').
    call TimerStart(udg_timer_premass, 0.1, false, null)
    call TriggerExecute(gg_trg_Overdrive)
    call FF_E2E_After(0.6, function FF_E2E_BtStep7Overdrive)
endfunction

function FF_E2E_BtStep5T3Spawn takes nothing returns nothing
    local integer n = FF_E2E_BtCountTroops(Player(0), 'hspt')
    local boolean swOk = false
    local integer spent = 0
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("t3_spawn,base=" + FF_us_Id2S(GetUnitTypeId(udg_base[1])) + ",hspt=" + I2S(n))
    // Race-switch Human T3 ('h00V') -> Night Elf T3 switch ('h028', 400g, 5s).
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set FF_E2E_btGold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set swOk = IssueImmediateOrderById(udg_base[1], 'h028')
    set spent = FF_E2E_btGold - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call FF_E2E_Row("switch_order,ok=" + FF_E2E_Bool(swOk) + ",spent=" + I2S(spent))
    // Wait 5s upgrade + 7.5s spawn cycle.
    call FF_E2E_After(12.5, function FF_E2E_BtStep6SwitchSpawn)
endfunction

function FF_E2E_BtStep4T3Unlock takes nothing returns nothing
    local boolean ok = false
    local integer spent = 0
    call DestroyTimer(GetExpiredTimer())
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set FF_E2E_btGold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set ok = IssueImmediateOrderById(udg_base[1], 'h00V')
    set spent = FF_E2E_btGold - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call FF_E2E_Row("t3_unlock,r00e=" + I2S(GetPlayerTechCount(Player(0), 'R00E', true)) + ",ok=" + FF_E2E_Bool(ok) + ",spent=" + I2S(spent))
    // Wait 5s upgrade + 7.5s spawn cycle ('hspt' spawns on 6.25s loop).
    call FF_E2E_After(12.5, function FF_E2E_BtStep5T3Spawn)
endfunction

function FF_E2E_BtStep3T2Spawn takes nothing returns nothing
    local integer n = FF_E2E_BtCountTroops(Player(0), 'hmil')
    local boolean t3Blocked = false
    call DestroyTimer(GetExpiredTimer())
    set t3Blocked = not IssueImmediateOrderById(udg_base[1], 'h00V')
    call FF_E2E_Row("t2_spawn,base=" + FF_us_Id2S(GetUnitTypeId(udg_base[1])) + ",hmil=" + I2S(n) + ",t3_blocked=" + FF_E2E_Bool(t3Blocked))
    call TimerStart(udg_timer_tech_delay_t3, 0.1, false, null)
    call FF_E2E_After(0.5, function FF_E2E_BtStep4T3Unlock)
endfunction

function FF_E2E_BtStep2T2Unlock takes nothing returns nothing
    local boolean ok = false
    local integer spent = 0
    call DestroyTimer(GetExpiredTimer())
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set FF_E2E_btGold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set ok = IssueImmediateOrderById(udg_base[1], 'h00G')
    set spent = FF_E2E_btGold - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call FF_E2E_Row("t2_unlock,r00g=" + I2S(GetPlayerTechCount(Player(0), 'R00G', true)) + ",ok=" + FF_E2E_Bool(ok) + ",spent=" + I2S(spent))
    // Wait 5s upgrade + 7.5s spawn cycle ('hmil' spawns on 6.25s loop).
    call FF_E2E_After(12.5, function FF_E2E_BtStep3T2Spawn)
endfunction

function FF_E2E_BtStep1T1Spawn takes nothing returns nothing
    local integer n = FF_E2E_BtCountTroops(Player(0), 'hrif')
    local boolean t2Blocked = false
    call DestroyTimer(GetExpiredTimer())
    set t2Blocked = not IssueImmediateOrderById(udg_base[1], 'h00G')
    call FF_E2E_Row("t1_spawn,base=" + FF_us_Id2S(GetUnitTypeId(udg_base[1])) + ",hrif=" + I2S(n) + ",t2_blocked=" + FF_E2E_Bool(t2Blocked))
    call TimerStart(udg_timer_tech_delay_t2, 0.1, false, null)
    call FF_E2E_After(0.5, function FF_E2E_BtStep2T2Unlock)
endfunction

function FF_E2E_BtStep0T1Unlock takes nothing returns nothing
    local boolean ok = false
    local integer spent = 0
    call DestroyTimer(GetExpiredTimer())
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    set FF_E2E_btGold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    set ok = IssueImmediateOrderById(udg_base[1], 'h00W')
    set spent = FF_E2E_btGold - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call FF_E2E_Row("t1_unlock,r00d=" + I2S(GetPlayerTechCount(Player(0), 'R00D', true)) + ",ok=" + FF_E2E_Bool(ok) + ",spent=" + I2S(spent))
    // Wait 5s upgrade + 9.5s spawn cycle ('hrif' spawns on 8.75s loop).
    call FF_E2E_After(14.5, function FF_E2E_BtStep1T1Spawn)
endfunction

function FF_E2E_BtStart takes nothing returns nothing
    local boolean t1Blocked = false
    local boolean odBlocked = false
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Ok()
    set FF_E2E_btShop = FF_E2E_BtFindShop()
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    // Verify WC3 engine rejects T1 upgrade ('h00W') and Overdrive research ('R009') before unlock.
    set t1Blocked = not IssueImmediateOrderById(udg_base[1], 'h00W')
    set odBlocked = not IssueImmediateOrderById(FF_E2E_btShop, 'R009')
    call FF_E2E_Row("locked,shop=" + FF_E2E_Bool(FF_E2E_btShop != null) + ",t1_blocked=" + FF_E2E_Bool(t1Blocked) + ",od_blocked=" + FF_E2E_Bool(odBlocked))
    // Fast-forward T1 tech delay (default 240s).
    call TimerStart(udg_timer_tech_delay_t1, 0.1, false, null)
    call FF_E2E_After(0.5, function FF_E2E_BtStep0T1Unlock)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("bases_tech")
    call FF_E2E_After(3.0, function FF_E2E_BtStart)
endfunction
