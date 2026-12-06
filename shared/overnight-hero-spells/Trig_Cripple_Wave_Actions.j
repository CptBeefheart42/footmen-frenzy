function Trig_Cripple_Wave_Actions takes nothing returns nothing
    // DEFINE SEARING BULLET DAMAGE PER LEVEL:
    if ( Trig_Cripple_Wave_Func002C() ) then
        set udg_QS_Damage_Copy[1]=80.00
        set udg_QS_Damage_Copy[2]=175.00
        set udg_QS_Damage_Copy[3]=275.00
        set udg_QS_Damage_Copy[4]=325.00
        set udg_QS_Damage_Copy[5]=425.00
        set udg_QS_Damage_Copy[6]=525.00
    else
    endif
    //                                                                                                     
    set udg_QS_Point_Copy[0]=GetUnitLoc(GetTriggerUnit())
    set udg_QS_Point_Copy[1]=GetSpellTargetLoc()
    set udg_QS_Angle_Copy=AngleBetweenPoints(udg_QS_Point_Copy[0], udg_QS_Point_Copy[1])
    //                                                                                                     
    // Missile Properties:
    set udg_MissileSource=GetTriggerUnit()
    set udg_MissileStart=GetUnitLoc(udg_MissileSource)
    set udg_MissileFinish=PolarProjectionBJ(udg_QS_Point_Copy[0], 1300.00, udg_QS_Angle_Copy)
    set udg_MissileOwner=GetOwningPlayer(udg_MissileSource)
    set udg_MissileModel="war3mapImported\\ArcaneMissileComplete.mdx"
    set udg_MissileScale=1.00
    set udg_MissileCollision=100.00
    set udg_MissileStartZ=90.00
    set udg_MissileFinishZ=90.00
    set udg_MissileSpeed=2200.00
    set udg_MissileVision=300.00
    set udg_MissileData=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_MissileSource)
    //                                                                                                     
    // Missile Events:
    set udg_Missile_onHit=gg_trg_Cripple_Wave_OnHit
    //                                                                                                     
    // Launch Missile:
    call TriggerExecute(gg_trg_MissileCreate)
    //                                                                                                     
    call RemoveLocation(udg_QS_Point_Copy[0])
    call RemoveLocation(udg_QS_Point_Copy[1])
endfunction
