function Trig_Medivh_Gust_Cast_Actions takes nothing returns nothing
    // Shockwave System variables:
    set udg_SW_Max=( udg_SW_Max + 1 )
    set udg_SW_Caster[udg_SW_Max]=GetTriggerUnit()
    set udg_SW_Point[0]=GetUnitLoc(GetTriggerUnit())
    set udg_SW_Point[1]=GetSpellTargetLoc()
    set udg_SW_Lvl[udg_SW_Max]=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())
    set udg_SW_WaveEffect[udg_SW_Max]="Abilities\\Spells\\Other\\Tornado\\TornadoElementalSmall.mdl"
    set udg_SW_WaveEffectEnd[udg_SW_Max]=""
    set udg_SW_LoopingSfx[udg_SW_Max]=false
    set udg_SW_ExtraEffectTargetCheck[udg_SW_Max]=true
    set udg_SW_ExtraEffectTarget[udg_SW_Max]=gg_trg_Medivh_Gust_Stun
    set udg_SW_AffectAlly[udg_SW_Max]=false
    set udg_SW_AffectEnemy[udg_SW_Max]=true
    set udg_SW_AffectAir[udg_SW_Max]=true
    set udg_SW_AffectGround[udg_SW_Max]=true
    set udg_SW_AffectStructure[udg_SW_Max]=false
    set udg_SW_OneInstance[udg_SW_Max]=true
    set udg_SW_AttackType[udg_SW_Max]=ATTACK_TYPE_NORMAL
    set udg_SW_DamageType[udg_SW_Max]=DAMAGE_TYPE_MAGIC
    set udg_SW_Attachment="origin"
    if ( Trig_Medivh_Gust_Cast_Func022C() ) then
        set udg_SW_WaveEffect[udg_SW_Max]="units\\human\\WaterElemental\\WaterElemental"
    else
    endif
    //                                                                                                                         
    // ====================================================
    // STATS PER LEVEL:
    set udg_SW_Damage[1]=70.00
    set udg_SW_Damage[2]=120.00
    set udg_SW_Damage[3]=155.00
    set udg_SW_Damage[4]=210.00
    set udg_SW_Damage[5]=275.00
    set udg_SW_Damage[6]=425.00
    set udg_SW_Distance[1]=700.00
    set udg_SW_Distance[2]=800.00
    set udg_SW_Distance[3]=850.00
    set udg_SW_Distance[4]=900.00
    set udg_SW_Distance[5]=950.00
    set udg_SW_Distance[6]=1000.00
    // Define any constant values here (values that don't change per level):
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=6
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        set udg_SW_AreaInitial[GetForLoopIndexA()]=150.00
        set udg_SW_AreaFinal[GetForLoopIndexA()]=165.00
        set udg_SW_Speed[GetForLoopIndexA()]=1025.00
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    // ====================================================
    //                                                                                                                         
    call TriggerExecute(gg_trg_Shockwave_Cast)
    //                                                                                                                         
    // Note: The Dummy is created after running Shockwave Cast up above.
    // Change the Dummy unit's size to scale the Missile art:
    call SetUnitScalePercent(udg_SW_Dummy[udg_SW_Max], 400.00, 400.00, 400.00)
endfunction
