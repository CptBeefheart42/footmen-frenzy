function Trig_BASE__Overdrive_Start_Conditions takes nothing returns boolean
    if ( not ( GetSpellAbilityId() == 'A082' ) ) then
        return false
    endif
    return true
endfunction

function InitTrig_BASE__Overdrive_Start takes nothing returns nothing
    set gg_trg_BASE__Overdrive_Start=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_BASE__Overdrive_Start, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_BASE__Overdrive_Start, Condition(function Trig_BASE__Overdrive_Start_Conditions))
    call TriggerAddAction(gg_trg_BASE__Overdrive_Start, function Trig_BASE__Overdrive_Start_Actions)
endfunction

function Trig_BASE__Overdrive_END_Actions takes nothing returns nothing
    local timer expired=GetExpiredTimer()
    local integer playerNumber=1
    loop
        exitwhen playerNumber > 12
        if udg_timer_overdrive[playerNumber] == expired then
            set udg_number_of_spawned_units[playerNumber]=1
            set expired=null
            return
        endif
        set playerNumber=playerNumber + 1
    endloop
    set expired=null
endfunction

function InitTrig_BASE__Overdrive_END takes nothing returns nothing
    set gg_trg_BASE__Overdrive_END=CreateTrigger()
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[1])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[2])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[3])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[4])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[5])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[6])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[7])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[8])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[9])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[10])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[11])
    call TriggerRegisterTimerExpireEventBJ(gg_trg_BASE__Overdrive_END, udg_timer_overdrive[12])
    call TriggerAddAction(gg_trg_BASE__Overdrive_END, function Trig_BASE__Overdrive_END_Actions)
endfunction
