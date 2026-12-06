function Trig_HERO_Summon_Brewer_Stats_Actions takes nothing returns nothing
    local unit summoner= GetSummoningUnit()
    local unit summoned= GetSummonedUnit()
    // Event responses are not reliable after a wait: if this trigger fires again while this
    // thread sleeps, the natives below return the NEWER event. Locals are per-thread, so the
    // values are captured up front and the shared globals rebuilt from them after the wait.
    call TriggerSleepAction(0.50)
    set udg_temp_unit=summoner
    set udg_spawned_unit[1]=summoned
    set udg_temp_player=GetOwningPlayer(udg_temp_unit)
    set udg_temp_playernumber=GetConvertedPlayerId(udg_temp_player)
    set udg_abilitylevel=GetUnitAbilityLevelSwapped('A0F2', udg_herO[udg_temp_playernumber])
    set udg_temp_int=1
    set udg_summon_hp[1]=800
    set udg_summon_hp[2]=1100
    set udg_summon_hp[3]=1700
    set udg_summon_hp[4]=2250
    set udg_summon_hp[5]=2850
    set udg_summon_hp[6]=3250
    set udg_summon_att_base[1]=15
    set udg_summon_att_base[2]=28
    set udg_summon_att_base[3]=44
    set udg_summon_att_base[4]=55
    set udg_summon_att_base[5]=72
    set udg_summon_att_base[6]=105
    set udg_summon_bounty[1]=20
    set udg_summon_bounty[2]=25
    set udg_summon_bounty[3]=30
    set udg_summon_bounty[4]=40
    set udg_summon_bounty[5]=50
    set udg_summon_bounty[6]=60
    set udg_summon_armor[1]=3.00
    set udg_summon_armor[2]=5.00
    set udg_summon_armor[3]=6.00
    set udg_summon_armor[4]=9.00
    set udg_summon_armor[5]=10.00
    set udg_summon_armor[6]=13.00
    // ability levels
    if ( Trig_HERO_Summon_Brewer_Stats_Func035C() ) then
        call UnitAddAbilityBJ('A0BU', udg_spawned_unit[1])
        call BlzSetUnitAttackCooldown(udg_spawned_unit[udg_temp_int], 1.25, 1)
        call BlzSetUnitWeaponIntegerFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_WEAPON_IF_ATTACK_ATTACK_TYPE, 0, 4)
    else
        call DoNothing()
    endif
    if ( Trig_HERO_Summon_Brewer_Stats_Func036C() ) then
        call UnitAddAbilityBJ('ACce', udg_spawned_unit[1])
        call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_SCALING_VALUE, 1.40)
    else
        call DoNothing()
    endif
    if ( Trig_HERO_Summon_Brewer_Stats_Func037C() ) then
        call UnitAddAbilityBJ('A0FW', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0F4', udg_spawned_unit[1])
        call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_SCALING_VALUE, 1.70)
        call UnitAddAbilityBJ('A0GF', udg_spawned_unit[1])
    else
        call DoNothing()
    endif
    if ( Trig_HERO_Summon_Brewer_Stats_Func038C() ) then
        call UnitAddAbilityBJ('A08R', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0F4', udg_spawned_unit[1])
        call UnitAddAbilityBJ('ANta', udg_spawned_unit[1])
        call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_SCALING_VALUE, 1.85)
        call UnitAddAbilityBJ('A0GF', udg_spawned_unit[1])
    else
        call DoNothing()
    endif
    if ( Trig_HERO_Summon_Brewer_Stats_Func039C() ) then
        call UnitAddAbilityBJ('A08Q', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0F4', udg_spawned_unit[1])
        call UnitAddAbilityBJ('ANta', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0GF', udg_spawned_unit[1])
        call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_SCALING_VALUE, 2.00)
    else
        call DoNothing()
    endif
    if ( Trig_HERO_Summon_Brewer_Stats_Func040C() ) then
        call UnitAddAbilityBJ('A02E', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0F4', udg_spawned_unit[1])
        call UnitAddAbilityBJ('ANta', udg_spawned_unit[1])
        call UnitAddAbilityBJ('ACmi', udg_spawned_unit[1])
        call UnitAddAbilityBJ('A0GF', udg_spawned_unit[1])
        call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_SCALING_VALUE, 2.25)
    else
        call DoNothing()
    endif
    // unit stats
    call BlzSetUnitMaxHP(udg_spawned_unit[udg_temp_int], udg_summon_hp[udg_abilitylevel])
    call BlzSetUnitRealFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_RF_HP, I2R(BlzGetUnitMaxHP(udg_spawned_unit[udg_temp_int])))
    call BlzSetUnitArmor(udg_spawned_unit[udg_temp_int], udg_summon_armor[udg_abilitylevel])
    call BlzSetUnitBaseDamage(udg_spawned_unit[udg_temp_int], udg_summon_att_base[udg_abilitylevel], 0)
    call BlzSetUnitIntegerFieldBJ(udg_spawned_unit[udg_temp_int], UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, udg_summon_bounty[udg_abilitylevel])
    set summoner=null
    set summoned=null
endfunction
