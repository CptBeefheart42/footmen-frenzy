function Trig_TheNook_Reap_Cast_Actions takes nothing returns nothing
    set udg_TheNook=GetTriggerUnit()
    //                                                                                                                    
    set udg_TheNook_Points[0]=GetUnitLoc(udg_TheNook)
    //                                                                                                                    
    // DEFINE THE DAMAGE DEALT PER [LEVEL]:
    if ( Trig_TheNook_Reap_Cast_Func006C() ) then
        set udg_TheNook_R_Damage_Per_Lvl[1]=80.00
        set udg_TheNook_R_Damage_Per_Lvl[2]=110.00
        set udg_TheNook_R_Damage_Per_Lvl[3]=180.00
        set udg_TheNook_R_Damage_Per_Lvl[4]=245.00
        set udg_TheNook_R_Damage_Per_Lvl[5]=285.00
        set udg_TheNook_R_Damage_Per_Lvl[6]=460.00
    else
    endif
    //                                                                                                                    
    // Get ability level for scaling stats:
    set udg_TheNook_Integer[0]=GetUnitAbilityLevelSwapped('AREA', udg_TheNook)
    //                                                                                                                    
    // Create the dummy:
    //                                                                                                                    
    // AoE damage:
    set udg_TheNook_Real[0]=udg_TheNook_R_Damage_Per_Lvl[udg_TheNook_Integer[0]]
    set udg_TheNook_Real[1]=( udg_TheNook_Real[0] * ( 1.00 + ( I2R(udg_TheNook_Integer[0]) * 0.05 ) ) )
    //                                                                                                                    
    set udg_TheNook_Temp_Group=GetUnitsInRangeOfLocAll(340.00, udg_TheNook_Points[0])
    call RemoveLocation(udg_TheNook_Points[0])
    //                                                                                                                    
    call ForGroupBJ(udg_TheNook_Temp_Group, function Trig_TheNook_Reap_Cast_Func026A)
    //                                                                                                                    
    call DestroyGroup(udg_TheNook_Temp_Group)
endfunction
