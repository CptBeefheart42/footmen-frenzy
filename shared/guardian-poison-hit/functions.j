function GPS_Hit takes unit caster, unit victim, real amount returns nothing
    if GetUnitTypeId(caster) != 0 and GetUnitTypeId(victim) != 0 and GetWidgetLife(victim) > 0.405 and not IsUnitType(victim, UNIT_TYPE_DEAD) and amount > 0.0 then
        call UnitDamageTarget(caster, victim, amount, false, false, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC, null)
    endif
endfunction
