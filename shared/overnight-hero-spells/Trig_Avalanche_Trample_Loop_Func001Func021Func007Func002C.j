function Trig_Avalanche_Trample_Loop_Func001Func021Func007Func002C takes nothing returns boolean
    if ( not ( IsUnitAliveBJ(udg_Avalanche_TR_Caster[0]) == true ) ) then
        return false
    endif
    if ( not ( IsUnitEnemy(udg_Avalanche_TR_Caster[0], GetOwningPlayer(udg_Avalanche_TR_Caster[udg_Avalanche_TR_Loop])) == true ) ) then
        return false
    endif
    if ( not ( IsUnitInGroup(udg_Avalanche_TR_Caster[0], udg_Avalanche_TR_Group_Limit[udg_Avalanche_TR_Loop]) == false ) ) then
        return false
    endif
    if ( not ( IsUnitType(udg_Avalanche_TR_Caster[0], UNIT_TYPE_STRUCTURE) == false ) ) then
        return false
    endif
    if ( not ( BlzIsUnitInvulnerable(udg_Avalanche_TR_Caster[0]) == false ) ) then
        return false
    endif
    if ( not ( IsUnitType(udg_Avalanche_TR_Caster[0], UNIT_TYPE_MAGIC_IMMUNE) == false ) ) then
        return false
    endif
    return true
endfunction
