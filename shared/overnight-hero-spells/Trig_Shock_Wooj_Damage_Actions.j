function Trig_Shock_Wooj_Damage_Actions takes nothing returns nothing
    set udg_WooJ_Shock_Damage[1]=100.00
    set udg_WooJ_Shock_Damage[2]=210.00
    set udg_WooJ_Shock_Damage[3]=300.00
    set udg_WooJ_Shock_Damage[4]=350.00
    set udg_WooJ_Shock_Damage[5]=450.00
    set udg_WooJ_Shock_Damage[6]=550.00
    call UnitDamageTargetBJ(GetTriggerUnit(), GetSpellTargetUnit(), udg_WooJ_Shock_Damage[GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())], ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
endfunction
