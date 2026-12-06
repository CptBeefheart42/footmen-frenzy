function Trig_Staff_of_the_River_Actions takes nothing returns nothing
    local location jungleCastOrigin
    set udg_MonkeyKing=GetTriggerUnit()
    // DEFINE HEALING PER LEVEL:
    set udg_Jungle_Heal[1]=85.00
    set udg_Jungle_Heal[2]=125.00
    set udg_Jungle_Heal[3]=180.00
    set udg_Jungle_Heal[4]=225.00
    set udg_Jungle_Heal[5]=275.00
    set udg_Jungle_Heal[6]=375.00
    //                                                                                                     
    set udg_Jungle_Point[0]=GetUnitLoc(GetTriggerUnit())
    set udg_Jungle_Point[1]=GetSpellTargetLoc()
    set udg_Jungle_Angle=AngleBetweenPoints(udg_Jungle_Point[0], udg_Jungle_Point[1])
    //                                                                                                     
    // Missile Properties:
    set udg_MissileSource=GetTriggerUnit()
    set jungleCastOrigin=GetUnitLoc(GetTriggerUnit())
    set udg_MissileStart=PolarProjectionBJ(jungleCastOrigin, 150.00, udg_Jungle_Angle)
    call RemoveLocation(jungleCastOrigin)
    set jungleCastOrigin=null
    set udg_MissileFinish=PolarProjectionBJ(udg_Jungle_Point[0], 950.00, udg_Jungle_Angle)
    set udg_MissileOwner=GetOwningPlayer(udg_MissileSource)
    set udg_MissileModel="war3mapImported\\Scepter of the Tides.mdx"
    set udg_MissileScale=3.00
    set udg_MissileCollision=90.00
    set udg_MissileStartZ=90.00
    set udg_MissileFinishZ=90.00
    set udg_MissileSpeed=1300.00
    set udg_MissileVision=300.00
    set udg_MissileData=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_MissileSource)
    //                                                                                                     
    // Missile Events:
    set udg_Missile_onHit=gg_trg_Staff_of_the_River_OnHit
    //                                                                                                     
    // Launch Missile:
    call TriggerExecute(gg_trg_MissileCreate)
    //                                                                                                     
    call RemoveLocation(udg_Jungle_Point[0])
    call RemoveLocation(udg_Jungle_Point[1])
endfunction
