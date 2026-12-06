function Trig_HERO_Thor_Mjolnir_Loop_Actions takes nothing returns nothing
    set udg_X=1
    loop
        exitwhen udg_X > 12
        if ( Trig_HERO_Thor_Mjolnir_Loop_Func001Func001C() ) then
            set udg_mjolnir_start_location[udg_X]=GetUnitLoc(udg_herO[udg_X])
            if ( Trig_HERO_Thor_Mjolnir_Loop_Func001Func001Func003C() ) then
                set udg_mjolnir_location[udg_X]=GetUnitLoc(udg_herO[udg_X])
                set udg_mjolnir_active[udg_X]=false
            else
                set udg_mjolnir_location[udg_X]=PolarProjectionBJ(udg_mjolnir_location[udg_X], 20.00, udg_mjolnir_degree[udg_X])
            endif
            call SetUnitPositionLocFacingBJ(udg_dummy_mjolnir[udg_X], udg_mjolnir_location[udg_X], udg_mjolnir_degree[udg_X])
            set udg_mjolnir_target[udg_X]=GetUnitsInRangeOfLocMatching(120.00, udg_mjolnir_location[udg_X], Condition(function Trig_HERO_Thor_Mjolnir_Loop_Func001Func001Func005002003))
            if ( Trig_HERO_Thor_Mjolnir_Loop_Func001Func001Func006C() ) then
                call ForGroupBJ(GetRandomSubGroup(1, udg_mjolnir_target[udg_X]), function Trig_HERO_Thor_Mjolnir_Loop_Func001Func001Func006Func001A)
                call UnitApplyTimedLifeBJ(0.10, 'BTLF', udg_dummy_mjolnir[udg_X])
                call SetUnitPositionLocFacingBJ(udg_herO[udg_X], udg_mjolnir_location[udg_X], udg_mjolnir_degree[udg_X])
                call RemoveLocation(udg_mjolnir_location[udg_X])
                call RemoveLocation(udg_mjolnir_start_location[udg_X])
                set udg_mjolnir_active[udg_X]=false
                call DisableTrigger(GetTriggeringTrigger())
            else
            endif
            if ( Trig_HERO_Thor_Mjolnir_Loop_Func001Func001Func007C() ) then
                call RemoveUnit(udg_dummy_mjolnir[udg_X])
                call RemoveLocation(udg_mjolnir_location[udg_X])
                set udg_mjolnir_active[udg_X]=false
                call RemoveLocation(udg_mjolnir_start_location[udg_X])
                call DisableTrigger(GetTriggeringTrigger())
            else
            endif
            call DestroyGroup(udg_mjolnir_target[udg_X])
        else
            call DoNothing()
        endif
        set udg_X=udg_X + 1
    endloop
endfunction
