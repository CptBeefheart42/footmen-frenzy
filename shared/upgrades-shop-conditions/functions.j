function Trig_Upgrades_level_Conditions takes nothing returns boolean
    if ( not ( GetUnitTypeId(GetTriggerUnit()) == 'n003' ) ) then
        return false
    endif
    return true
endfunction

function Trig_Upgrades_level_Func002Func002C takes nothing returns boolean
    if ( not ( GetResearched() == 'R009' ) ) then
        return false
    endif
    return true
endfunction
