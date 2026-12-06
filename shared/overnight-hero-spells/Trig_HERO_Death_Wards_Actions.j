function Trig_HERO_Death_Wards_Actions takes nothing returns nothing
    local unit ward
    local effect marker
    // SET BASE VARIABLE
    set udg_temp_unit=GetTriggerUnit()
    set udg_temp_player=GetOwningPlayer(udg_temp_unit)
    set udg_temp_playernumber=GetConvertedPlayerId(udg_temp_player)
    set udg_temp_point=GetSpellTargetLoc()
    set udg_abilitylevel=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_temp_unit)
    set udg_ward_hp[1]=50
    set udg_ward_hp[2]=100
    set udg_ward_hp[3]=125
    set udg_ward_hp[4]=175
    set udg_ward_hp[5]=200
    set udg_ward_hp[6]=250
    set udg_death_ward_bounty[1]=5
    set udg_death_ward_bounty[2]=8
    set udg_death_ward_bounty[3]=12
    set udg_death_ward_bounty[4]=15
    set udg_death_ward_bounty[5]=17
    set udg_death_ward_bounty[6]=20
    // CREATE WARD
    call CreateNUnitsAtLocFacingLocBJ(1, 'o011', udg_temp_player, udg_temp_point, udg_temp_point)
    call PlaySoundAtPointBJ(gg_snd_PlaceAncestralGuardian, 100, udg_temp_point, 0)
    set udg_deathward[udg_temp_playernumber]=GetLastCreatedUnit()
    set ward = udg_deathward[udg_temp_playernumber]
    set marker = AddSpecialEffectTarget("Abilities\\Spells\\Undead\\UnholyAura\\UnholyAura.mdl", ward, "origin")
    call SetUnitAbilityLevelSwapped('A0IP', udg_deathward[udg_temp_playernumber], udg_abilitylevel)
    call SetUnitAbilityLevelSwapped('A0F6', udg_deathward[udg_temp_playernumber], udg_abilitylevel)
    call SetUnitAbilityLevelSwapped('A0F0', udg_deathward[udg_temp_playernumber], udg_abilitylevel)
    call BlzSetUnitMaxHP(udg_deathward[udg_temp_playernumber], udg_ward_hp[udg_abilitylevel])
    call BlzSetUnitRealFieldBJ(udg_deathward[udg_temp_playernumber], UNIT_RF_HP, I2R(BlzGetUnitMaxHP(udg_deathward[udg_temp_playernumber])))
    call BlzSetUnitIntegerFieldBJ(udg_deathward[udg_temp_playernumber], UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, udg_death_ward_bounty[udg_abilitylevel])
    call UnitApplyTimedLifeBJ(8.50, 'Bhwd', udg_deathward[udg_temp_playernumber])
    call CreateNUnitsAtLocFacingLocBJ(1, 'dmmy', udg_temp_player, udg_temp_point, udg_temp_point)
    set udg_deathward_clap[udg_temp_playernumber]=GetLastCreatedUnit()
    call UnitAddAbilityBJ('A0F6', udg_deathward_clap[udg_temp_playernumber])
    call SetUnitAbilityLevelSwapped('A0F6', udg_deathward_clap[udg_temp_playernumber], udg_abilitylevel)
    call IssueImmediateOrderBJ(udg_deathward_clap[udg_temp_playernumber], "thunderclap")
    call UnitApplyTimedLifeBJ(0.10, 'BTLF', udg_deathward_clap[udg_temp_playernumber])
    call RemoveLocation(udg_temp_point)
    loop
        exitwhen GetUnitTypeId(ward) == 0 or GetWidgetLife(ward) <= 0.405
        call TriggerSleepAction(0.25)
    endloop
    call DestroyEffect(marker)
    set marker = null
    set ward = null
endfunction
