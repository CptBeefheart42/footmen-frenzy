function Trig_Warlock_Vengeance_Expire_Actions takes nothing returns nothing
    set udg_abilitylevel=GetUnitAbilityLevelSwapped('A080', udg_GST_Unit1)
    set udg_vengaence_point[99]=GetUnitLoc(udg_GST_Unit1)
    //                                                                              
    set udg_vengaence_point[100]=GetRandomLocInRect(RectFromCenterSizeBJ(udg_vengaence_point[99], 500.00, 500.00))
    call TerrainDeformationRippleBJ(1.25, false, udg_vengaence_point[100], 200.00, 300.00, 64, 0.50, 50.00)
    //                                                                              
    call AddSpecialEffectLocBJ(udg_vengaence_point[100], "Doodads\\Cinematic\\Lightningbolt\\Lightningbolt.mdl")
    set udg_DDE_Duration=0.75
    call TriggerExecute(gg_trg_DDE_Destroy_Last_Created_Effect)
    //                                                                              
    call CreateNUnitsAtLoc(1, 'dmmy', GetOwningPlayer(udg_GST_Unit1), udg_vengaence_point[100], bj_UNIT_FACING)
    set udg_DummyNew=GetLastCreatedUnit()
    call UnitApplyTimedLifeBJ(0.20, 'BTLF', udg_DummyNew)
    call UnitAddAbilityBJ('A08F', udg_DummyNew)
    call SetUnitAbilityLevelSwapped('A08F', udg_DummyNew, udg_abilitylevel)
    call IssueImmediateOrderBJ(udg_DummyNew, "stomp")
    //                                                                              
    call RemoveLocation(udg_vengaence_point[99])
    call RemoveLocation(udg_vengaence_point[100])
    //                                                                              
    set udg_Vengeance_Counter[GetUnitUserData(udg_GST_Unit1)]=( udg_Vengeance_Counter[GetUnitUserData(udg_GST_Unit1)] + 1 )
    if ( Trig_Warlock_Vengeance_Expire_Func022C() ) then
        call GST_DestroyTimer()
    else
    endif
endfunction
