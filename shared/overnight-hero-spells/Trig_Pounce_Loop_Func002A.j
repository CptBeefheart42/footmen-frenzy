function Trig_Pounce_Loop_Func002A takes nothing returns nothing
    set udg_HCr_Caster=GetEnumUnit()
    set udg_HCr_CV=GetUnitUserData(udg_HCr_Caster)
    if ( Trig_Pounce_Loop_Func002Func003C() ) then
        // This is a triggered Stun (It uses a counter system +1, -1 for tracking stun state):
        call BlzPauseUnitEx(udg_HCr_Caster, true)
        set udg_HCr_Elapsed_Time[udg_HCr_CV]=0.01
        //                                                                                                                    
        // Optional animation to be played while in the air:
        call SetUnitAnimation(udg_HCr_Caster, "attack")
        call QueueUnitAnimationBJ(udg_HCr_Caster, "stand")
        call AddSpecialEffectTargetUnitBJ("weapon", udg_HCr_Caster, "Abilities\\Spells\\Other\\HealingSpray\\HealBottleMissile.mdl")
        call DestroyEffectBJ(GetLastCreatedEffectBJ())
    else
    endif
    //                                                                                                                    
    // Time_Elapsed should increase by the Periodic Interval amount (0.02 by default):
    set udg_HCr_Elapsed_Time[udg_HCr_CV]=( udg_HCr_Elapsed_Time[udg_HCr_CV] + 0.02 )
    //                                                                                                                    
    set udg_HCr_Point[0]=GetUnitLoc(udg_HCr_Caster)
    //                                                                                                                    
    // Get the destination:
    set udg_HCr_Point[1]=PolarProjectionBJ(udg_HCr_Point[0], udg_HCr_Speed[udg_HCr_CV], udg_HCr_Angle[udg_HCr_CV])
    //                                                                                                                    
    call SetUnitPositionLoc(udg_HCr_Caster, udg_HCr_Point[1])
    call SetUnitX(udg_HCr_Caster, GetLocationX(udg_HCr_Point[1]))
    call SetUnitY(udg_HCr_Caster, GetLocationY(udg_HCr_Point[1]))
    //                                                                                                                    
    call RemoveLocation(udg_HCr_Point[0])
    call RemoveLocation(udg_HCr_Point[1])
    //                                                                                                                    
    // Adjust flying height of the unit:
    set udg_HCr_Height[0]=( ( udg_HCr_Height_Rate[udg_HCr_CV] * udg_HCr_Elapsed_Time[udg_HCr_CV] ) - ( udg_HCr_Height_Factor[udg_HCr_CV] * ( udg_HCr_Height_Rate[udg_HCr_CV] * ( udg_HCr_Elapsed_Time[udg_HCr_CV] * udg_HCr_Elapsed_Time[udg_HCr_CV] ) ) ) )
    call SetUnitFlyHeightBJ(udg_HCr_Caster, ( GetUnitDefaultFlyHeight(udg_HCr_Caster) + udg_HCr_Height[0] ), 0.00)
    //                                                                                                                    
    // Check if the duration is finished or if the caster died:
    if ( Trig_Pounce_Loop_Func002Func025C() ) then
        call GroupRemoveUnitSimple(udg_HCr_Caster, udg_Pounce_Group)
        set udg_Pounce_Count=( udg_Pounce_Count - 1 )
        if ( Trig_Pounce_Loop_Func002Func025Func004C() ) then
            call DisableTrigger(gg_trg_Pounce_Loop)
        else
        endif
        //                                                                                                                    
        // For some reason Collision no longer turns off/on (1.35/1.36 bug):
        call SetUnitPathing(udg_HCr_Caster, true)
        //                                                                                                                    
        // This removes a triggered Stun from the unit (It uses a counter system +1, -1 for tracking stun state):
        call BlzPauseUnitEx(udg_HCr_Caster, false)
        //                                                                                                                    
        call SetUnitFlyHeightBJ(udg_HCr_Caster, GetUnitDefaultFlyHeight(udg_HCr_Caster), 0.00)
        //                                                                                                                    
        // Damage and slow if the caster unit is still alive:
        if ( Trig_Pounce_Loop_Func002Func025Func015C() ) then
            set udg_HCr_Point[0]=GetUnitLoc(udg_HCr_Caster)
            call SetUnitPositionLoc(udg_HCr_Caster, udg_HCr_Point[0])
            call SetUnitInvulnerable(udg_HCr_Caster, false)
            //                                                                                                                    
            //                                                                                                                    
            // Damage nearby enemy units and heal nearby allied units:
            set udg_HCr_Nearby_Group=GetUnitsInRangeOfLocAll(225.00, udg_HCr_Point[0])
            call ForGroupBJ(udg_HCr_Nearby_Group, function Trig_Pounce_Loop_Func002Func025Func015Func008A)
            //                                                                                                                    
            call RemoveLocation(udg_HCr_Point[0])
            call DestroyGroup(udg_HCr_Nearby_Group)
        else
        endif
    else
    endif
    //                                                                                                                    
endfunction
