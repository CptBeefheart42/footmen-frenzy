function Trig_HERO_Dark_Ranger_Mass_Charm_Conditions takes nothing returns boolean
    if ( not ( udg_b1ik[GetConvertedPlayerId(GetTriggerPlayer())] == false ) ) then
        return false
    endif
    if ( not Trig_HERO_Dark_Ranger_Mass_Charm_Func002C() ) then
        return false
    endif
    return true
endfunction
