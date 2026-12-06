function Trig_HERO_Absinthe_Actions takes nothing returns nothing
    set udg_temp_unit=GetTriggerUnit()
    set udg_temp_point=GetSpellTargetLoc()
    set udg_abilitylevel=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_temp_unit)
    set udg_temp_unitgroup=GetUnitsInRangeOfLocMatching(BlzGetAbilityRealLevelField(BlzGetUnitAbility(udg_temp_unit, GetSpellAbilityId()), ABILITY_RLF_AREA_OF_EFFECT, udg_abilitylevel - 1), udg_temp_point, Condition(function Trig_HERO_Absinthe_Func008002003))
    call ForGroupBJ(udg_temp_unitgroup, function Trig_HERO_Absinthe_Func009A)
    call RemoveLocation(udg_temp_point)
    call DestroyGroup(udg_temp_unitgroup)
endfunction
