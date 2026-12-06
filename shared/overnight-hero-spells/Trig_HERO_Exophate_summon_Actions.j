function Trig_HERO_Exophate_summon_Actions takes nothing returns nothing
    set udg_temp_unit=GetTriggerUnit()
    set udg_temp_player=GetOwningPlayer(udg_temp_unit)
    set udg_temp_playernumber=GetConvertedPlayerId(GetOwningPlayer(udg_temp_unit))
    set udg_temp_point_caster=GetUnitLoc(GetTriggerUnit())
    set udg_abilitylevel=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())
    call CreateNUnitsAtLoc(1, 'h01K', udg_temp_player, udg_temp_point_caster, bj_UNIT_FACING)
    set udg_dummy=GetLastCreatedUnit()
    call UnitAddAbilityBJ('Acri', udg_dummy)
    call SetUnitAbilityLevelSwapped('Acri', udg_dummy, udg_abilitylevel)
    call IssueTargetOrderBJ(udg_dummy, "cripple", udg_temp_unit)
    call UnitApplyTimedLifeBJ(0.10, 'BTLF', udg_dummy)
    if ( Trig_HERO_Exophate_summon_Func013C() ) then
        set udg_temp_int=GetRandomInt(0, 29)
        set udg_temp_int=GetRandomInt(0, 29)
    else
        set udg_temp_int=GetRandomInt(0, 28)
        set udg_temp_int=GetRandomInt(0, 28)
    endif
    set udg_random_creep[22]='h000'
    set udg_random_creep[21]='h000'
    set udg_random_creep[1]='h000'
    set udg_random_creep[2]='h00R'
    set udg_random_creep[25]='h00R'
    set udg_random_creep[24]='uobs'
    set udg_random_creep[18]='uobs'
    set udg_random_creep[29]='n005'
    set udg_random_creep[20]='n011'
    set udg_random_creep[6]='n00S'
    set udg_random_creep[0]='n00A'
    set udg_random_creep[30]='o00K'
    set udg_random_creep[11]='n00Q'
    set udg_random_creep[27]='n052'
    set udg_random_creep[3]='n033'
    set udg_random_creep[17]='n033'
    set udg_random_creep[4]='o00H'
    set udg_random_creep[5]='n006'
    set udg_random_creep[7]='n001'
    set udg_random_creep[8]='o00H'
    set udg_random_creep[9]='n011'
    set udg_random_creep[10]='n005'
    set udg_random_creep[12]='n052'
    set udg_random_creep[13]='ushd'
    set udg_random_creep[14]='nws1'
    set udg_random_creep[15]='hrdh'
    set udg_random_creep[16]='uobs'
    set udg_random_creep[19]='n00T'
    set udg_random_creep[23]='n006'
    set udg_random_creep[26]='n001'
    set udg_random_creep[28]='n00S'
    set udg_random_creep[29]='n00U'
    call CreateNUnitsAtLoc(1, udg_random_creep[udg_temp_int], udg_temp_player, udg_temp_point_caster, bj_UNIT_FACING)
    call RemoveLocation(udg_temp_point_caster)
endfunction
