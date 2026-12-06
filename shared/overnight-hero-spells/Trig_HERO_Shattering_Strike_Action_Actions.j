function Trig_HERO_Shattering_Strike_Action_Actions takes nothing returns nothing
    local integer i= 0
    loop
    exitwhen i > 24
    set i=i + 1
    if GetExpiredTimer() == udg_timer_wrath[i] then
    set udg_X=i
    set i=100
    endif
    endloop
    //                                                                                            
    set udg_Wrath_Caster=udg_herO[udg_X]
    set udg_Wrath_Level=GetUnitAbilityLevelSwapped('A0NB', udg_Wrath_Caster)
    // 145 base AoE + 32 to account for the average collision size
    set udg_temp_AoE=300.00
    set udg_Wrath_Group=GetUnitsInRangeOfLocMatching(udg_temp_AoE, udg_wrath_point[udg_X], Condition(function Trig_HERO_Shattering_Strike_Action_Func015002003))
    call ForGroupBJ(udg_Wrath_Group, function Trig_HERO_Shattering_Strike_Action_Func016A)
    //                                                                                            
    // SLOW ALL UNITS
    set udg_Wrath_Damage[1]=250.00
    set udg_Wrath_Damage[2]=350.00
    set udg_Wrath_Damage[3]=500.00
    call CreateNUnitsAtLoc(1, 'dmmy', GetOwningPlayer(udg_Wrath_Caster), udg_wrath_point[udg_X], bj_UNIT_FACING)
    set udg_dummy=GetLastCreatedUnit()
    call UnitAddAbilityBJ('A0LT', udg_dummy)
    call SetUnitAbilityLevelSwapped('A0LT', udg_dummy, udg_Wrath_Level)
    call IssueImmediateOrderBJ(udg_dummy, "stomp")
    call UnitApplyTimedLifeBJ(0.20, 'BTLF', udg_dummy)
    //                                                                                            
    // Double damage on single target:
    if ( Trig_HERO_Shattering_Strike_Action_Func030C() ) then
        set udg_Wrath_Damage[0]=( udg_Wrath_Damage[udg_Wrath_Level] * 2.00 )
    else
        set udg_Wrath_Damage[0]=( udg_Wrath_Damage[udg_Wrath_Level] + 0.00 )
    endif
    //                                                                                            
    call ForGroupBJ(udg_Wrath_Group, function Trig_HERO_Shattering_Strike_Action_Func032A)
    //                                                                                            
    call RemoveLocation(udg_wrath_point[udg_X])
    call DestroyGroup(udg_Wrath_Group)
endfunction
