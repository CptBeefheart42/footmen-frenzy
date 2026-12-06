function Trig_HERO_Hook_Loop_Actions takes nothing returns nothing
    set udg_X=1
    loop
        exitwhen udg_X > 12
        if ( Trig_HERO_Hook_Loop_Func001Func001C() ) then
            set udg_abilitylevel=udg_hook_level[GetUnitUserData(udg_dummy_hook[udg_X])]
            call RemoveLocation(udg_hook_start_location[udg_X])
            set udg_hook_start_location[udg_X]=GetUnitLoc(udg_hook_caster[udg_X])
            if ( Trig_HERO_Hook_Loop_Func001Func001Func003C() ) then
                // SEND HOOK
                if ( Trig_HERO_Hook_Loop_Func001Func001Func003Func002C() ) then
                    set udg_hook_first[udg_X]=false
                    call RemoveLocation(udg_hook_location[udg_X])
                    set udg_hook_location[udg_X]=PolarProjectionBJ(udg_hook_start_location[udg_X], 65.00, udg_hook_degree[udg_X])
                    call AddLightningLoc("LEAS", udg_hook_start_location[udg_X], udg_hook_location[udg_X])
                    set udg_hook_lightning[udg_X]=GetLastCreatedLightningBJ()
                else
                    // Project first, then release the old handle: these used to leak
                    // one location per slot per tick.
                    set udg_temp_point=PolarProjectionBJ(udg_hook_location[udg_X], 65.00, udg_hook_degree[udg_X])
                    call RemoveLocation(udg_hook_location[udg_X])
                    set udg_hook_location[udg_X]=udg_temp_point
                endif
                call SetUnitPositionLocFacingBJ(udg_dummy_hook[udg_X], udg_hook_location[udg_X], udg_hook_degree[udg_X])
                call MoveLightningLoc(udg_hook_lightning[udg_X], udg_hook_start_location[udg_X], udg_hook_location[udg_X])
                if ( Trig_HERO_Hook_Loop_Func001Func001Func003Func005C() ) then
                    // NO TARGET, ACTIVATE RETURN
                    set udg_hook_send_active[udg_X]=false
                    set udg_hook_return_active[udg_X]=true
                    set udg_hook_target_aquired[udg_X]=false
                else
                    // TARGET FOUND , ACTIVATE RETURN
                    set udg_hook_target_group[udg_X]=GetUnitsInRangeOfLocMatching(120.00, udg_hook_location[udg_X], Condition(function Trig_HERO_Hook_Loop_Func001Func001Func003Func005Func003002003))
                    call ForGroupBJ(udg_hook_target_group[udg_X], function Trig_HERO_Hook_Loop_Func001Func001Func003Func005Func004A)
                    if ( Trig_HERO_Hook_Loop_Func001Func001Func003Func005Func005C() ) then
                        set udg_hook_send_active[udg_X]=false
                        set udg_hook_return_active[udg_X]=true
                        set udg_hook_target_aquired[udg_X]=true
                        set udg_hook_target[udg_X]=GroupPickRandomUnit(udg_hook_target_group[udg_X])
                    else
                        call DoNothing()
                    endif
                    call DestroyGroup(udg_hook_target_group[udg_X])
                    set udg_hook_target_group[udg_X]=null
                endif
            else
                call DoNothing()
            endif
            if ( Trig_HERO_Hook_Loop_Func001Func001Func004C() ) then
                // RETURN HOOK
                set udg_hook_degree[udg_X]=AngleBetweenPoints(udg_hook_start_location[udg_X], udg_hook_location[udg_X])
                set udg_temp_point=PolarProjectionBJ(udg_hook_location[udg_X], - 40.00, udg_hook_degree[udg_X])
                call RemoveLocation(udg_hook_location[udg_X])
                set udg_hook_location[udg_X]=udg_temp_point
                call SetUnitPositionLocFacingBJ(udg_dummy_hook[udg_X], udg_hook_location[udg_X], udg_hook_degree[udg_X])
                call SetUnitPositionLocFacingBJ(udg_hook_target[udg_X], udg_hook_location[udg_X], udg_hook_degree[udg_X])
                call MoveLightningLoc(udg_hook_lightning[udg_X], udg_hook_start_location[udg_X], udg_hook_location[udg_X])
                if ( Trig_HERO_Hook_Loop_Func001Func001Func004Func007C() ) then
                    // HOOK RETURNED
                    if ( Trig_HERO_Hook_Loop_Func001Func001Func004Func007Func004C() ) then
                        call UnitAddAbilityBJ('A0GX', udg_dummy_hook[udg_X])
                        call SetUnitAbilityLevelSwapped('A0GX', udg_dummy_hook[udg_X], udg_abilitylevel)
                        call IssueTargetOrderBJ(udg_dummy_hook[udg_X], "firebolt", udg_hook_target[udg_X])
                    else
                        call DoNothing()
                    endif
                    call Trig_HERO_Hook_Loop_Finish()
                else
                    call DoNothing()
                endif
            else
                call DoNothing()
            endif
        else
            call DoNothing()
        endif
        set udg_X=udg_X + 1
    endloop
    // Only park the loop once every slot is clear.
    if ( not Trig_HERO_Hook_Loop_AnyActive() ) then
        call DisableTrigger(GetTriggeringTrigger())
    endif
endfunction
