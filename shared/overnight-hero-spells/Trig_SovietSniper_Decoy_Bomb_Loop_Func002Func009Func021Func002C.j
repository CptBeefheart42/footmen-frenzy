function Trig_SovietSniper_Decoy_Bomb_Loop_Func002Func009Func021Func002C takes nothing returns boolean
    if ( not ( IsUnitAliveBJ(udg_SovietSniper_Unit[1]) == true ) ) then
        return false
    endif
    if ( not ( IsUnitEnemy(udg_SovietSniper_Unit[1], GetOwningPlayer(udg_SovietSniper_Unit[0])) == true ) ) then
        return false
    endif
    if ( not ( IsUnitType(udg_SovietSniper_Unit[1], UNIT_TYPE_STRUCTURE) == false ) ) then
        return false
    endif
    if ( not ( BlzIsUnitInvulnerable(udg_SovietSniper_Unit[1]) == false ) ) then
        return false
    endif
    if ( not ( IsUnitType(udg_SovietSniper_Unit[1], UNIT_TYPE_MAGIC_IMMUNE) == false ) ) then
        return false
    endif
    return true
endfunction
