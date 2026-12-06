function Trig_Avalanche_Toss_Start_Cast_Actions takes nothing returns nothing
    set udg_Avalanche_TS_Source[0]=GetTriggerUnit()
    set udg_Avalanche_TS_Point[0]=GetUnitLoc(udg_Avalanche_TS_Source[0])
    //                                                                                                                    
    // Display the total number of Seismic Fury stacks:
    set udg_Avalanche=GetTriggerUnit()
    call ConditionalTriggerExecute(gg_trg_Avalanche_Seismic_Fury_Floating_Text)
    //                                                                                                                    
    // Filter out unwanted units:
    set udg_Avalanche_TS_Nearby_Group=GetUnitsInRangeOfLocAll(350.00, udg_Avalanche_TS_Point[0])
    call ForGroupBJ(udg_Avalanche_TS_Nearby_Group, function Trig_Avalanche_Toss_Start_Cast_Func010A)
    //                                                                                                                    
    // Get the closest unit:
    set udg_Avalanche_TS_Distance_Check[0]=999999.00
    set udg_Avalanche_TS_Closest_Unit=null
    call ForGroupBJ(udg_Avalanche_TS_Nearby_Group, function Trig_Avalanche_Toss_Start_Cast_Func015A)
    //                                                                                                                    
    call RemoveLocation(udg_Avalanche_TS_Point[0])
    call DestroyGroup(udg_Avalanche_TS_Nearby_Group)
    //                                                                                                                    
    // If no unit was found then abort:
    if ( Trig_Avalanche_Toss_Start_Cast_Func021C() ) then
        return
    else
    endif
    //                                                                                                                    
    // Attach data to the unit being tossed:
    set udg_Avalanche_TS_CV=GetUnitUserData(udg_Avalanche_TS_Closest_Unit)
    //                                                                                                                    
    // ===============================
    // DEFINE THE HEIGHT AND DURATION (note that Height isn't precise so set it higher than intended):
    set udg_Avalanche_TS_Height[udg_Avalanche_TS_CV]=375.00
    set udg_Avalanche_TS_Duration[udg_Avalanche_TS_CV]=0.65
    // ===============================
    //                                                                                                                    
    set udg_Avalanche_TS_Source[udg_Avalanche_TS_CV]=udg_Avalanche_TS_Source[0]
    set udg_Avalanche_TS_Target[udg_Avalanche_TS_CV]=GetSpellTargetUnit()
    set udg_Avalanche_TS_Current_Time[udg_Avalanche_TS_CV]=0.00
    set udg_Avalanche_TS_Height_Rate[udg_Avalanche_TS_CV]=( 2.00 * udg_Avalanche_TS_Height[udg_Avalanche_TS_CV] )
    set udg_Avalanche_TS_Height_Factor[udg_Avalanche_TS_CV]=( 1.00 / udg_Avalanche_TS_Duration[udg_Avalanche_TS_CV] )
    //                                                                                                                    
    // For some reason Collision no longer turns off/on (1.35/1.36 bug):
    // Turn Collision Off (placeholder)
    //                                                                                                                    
    // The Storm Crow Form ability allows a non-Flying unit to have it's Flying Height adjusted:
    call UnitAddAbilityBJ('Arav', udg_Avalanche_TS_Closest_Unit)
    call UnitRemoveAbilityBJ('Arav', udg_Avalanche_TS_Closest_Unit)
    //                                                                                                                    
    // Turn on the Loop trigger which moves the Tossed units:
    if ( Trig_Avalanche_Toss_Start_Cast_Func046C() ) then
        // This is a triggered Stun (It uses a counter system +1, -1 for tracking stun state):
        call BlzPauseUnitEx(udg_Avalanche_TS_Closest_Unit, true)
        //                                                                                                                    
        call GroupAddUnitSimple(udg_Avalanche_TS_Closest_Unit, udg_Avalanche_TS_Target_Group)
        set udg_Avalanche_TS_Target_Count=( udg_Avalanche_TS_Target_Count + 1 )
        if ( Trig_Avalanche_Toss_Start_Cast_Func046Func006C() ) then
            call EnableTrigger(gg_trg_Avalanche_Toss_Loop)
        else
        endif
    else
    endif
endfunction
