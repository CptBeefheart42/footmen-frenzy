function Trig_Thunder_Axe_Actions takes nothing returns nothing
    // DEFINE HAMMER DAMAGE PER LEVEL:
    if ( Trig_Thunder_Axe_Func002C() ) then
        set udg_NS_Damage_Copy[1]=70.00
        set udg_NS_Damage_Copy[2]=110.00
        set udg_NS_Damage_Copy[3]=135.00
        set udg_NS_Damage_Copy[4]=215.00
        set udg_NS_Damage_Copy[5]=270.00
        set udg_NS_Damage_Copy[6]=370.00
    else
    endif
    //                                                                                                     
    set udg_NS_Point_Copy[0]=GetUnitLoc(GetTriggerUnit())
    set udg_NS_Point_Copy[1]=GetSpellTargetLoc()
    set udg_NS_Angle_Copy=AngleBetweenPoints(udg_NS_Point_Copy[0], udg_NS_Point_Copy[1])
    //                                                                                                     
    // Missile Properties:
    set udg_MissileSource=GetTriggerUnit()
    set udg_MissileStart=GetUnitLoc(udg_MissileSource)
    set udg_MissileFinish=PolarProjectionBJ(udg_NS_Point_Copy[0], 1100.00, udg_NS_Angle_Copy)
    set udg_MissileOwner=GetOwningPlayer(udg_MissileSource)
    set udg_MissileModel="war3mapImported\\Axe Missile-Small.mdx"
    set udg_MissileScale=2.00
    set udg_MissileCollision=75.00
    set udg_MissileStartZ=90.00
    set udg_MissileFinishZ=90.00
    set udg_MissileSpeed=1100.00
    set udg_MissileVision=300.00
    set udg_MissileData=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_MissileSource)
    //                                                                                                     
    // Missile Events:
    set udg_Missile_onHit=gg_trg_Axe_OnHit
    //                                                                                                     
    // Launch Missile:
    call TriggerExecute(gg_trg_MissileCreate)
    //                                                                                                     
    call RemoveLocation(udg_NS_Point_Copy[0])
    call RemoveLocation(udg_NS_Point_Copy[1])
endfunction
