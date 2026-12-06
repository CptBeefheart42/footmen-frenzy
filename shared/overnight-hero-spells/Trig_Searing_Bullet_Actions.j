function Trig_Searing_Bullet_Actions takes nothing returns nothing
    // DEFINE SEARING BULLET DAMAGE PER LEVEL:
    if ( Trig_Searing_Bullet_Func002C() ) then
        set udg_QS_Damage[1]=150.00
        set udg_QS_Damage[2]=250.00
        set udg_QS_Damage[3]=325.00
        set udg_QS_Damage[4]=400.00
        set udg_QS_Damage[5]=500.00
        set udg_QS_Damage[6]=700.00
    else
    endif
    //                                                                                                     
    set udg_QS_Point[0]=GetUnitLoc(GetTriggerUnit())
    set udg_QS_Point[1]=GetSpellTargetLoc()
    set udg_QS_Angle=AngleBetweenPoints(udg_QS_Point[0], udg_QS_Point[1])
    //                                                                                                     
    // Missile Properties:
    set udg_MissileSource=GetTriggerUnit()
    set udg_MissileStart=GetUnitLoc(udg_MissileSource)
    set udg_MissileFinish=PolarProjectionBJ(udg_QS_Point[0], 1350.00, udg_QS_Angle)
    set udg_MissileOwner=GetOwningPlayer(udg_MissileSource)
    set udg_MissileModel="war3mapImported\\Deadly Plumage HD Gold.mdx"
    set udg_MissileScale=0.60
    set udg_MissileCollision=60.00
    set udg_MissileStartZ=90.00
    set udg_MissileFinishZ=90.00
    set udg_MissileSpeed=1800.00
    set udg_MissileVision=300.00
    set udg_MissileData=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_MissileSource)
    //                                                                                                     
    // Missile Events:
    set udg_Missile_onHit=gg_trg_Searing_Bullet_OnHit
    //                                                                                                     
    // Launch Missile:
    call TriggerExecute(gg_trg_MissileCreate)
    //                                                                                                     
    call RemoveLocation(udg_QS_Point[0])
    call RemoveLocation(udg_QS_Point[1])
endfunction
