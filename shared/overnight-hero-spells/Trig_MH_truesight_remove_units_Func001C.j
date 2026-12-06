function Trig_MH_truesight_remove_units_Func001C takes nothing returns boolean
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n001' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'nwe1' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'nwe2' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'nwe3' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n00F' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n00G' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n01K' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n00W' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n00X' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'n00B' ) ) then
        return true
    endif
    if ( ( (GetUnitTypeId(GetTriggerUnit()) == 'e00R' or GetUnitTypeId(GetTriggerUnit()) == 'n5t1') ) ) then
        return true
    endif
    if ( ( (GetUnitTypeId(GetTriggerUnit()) == 'e00M' or GetUnitTypeId(GetTriggerUnit()) == 'n5t2') ) ) then
        return true
    endif
    if ( ( (GetUnitTypeId(GetTriggerUnit()) == 'e00N' or GetUnitTypeId(GetTriggerUnit()) == 'n5t3') ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'e00C' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'e006' ) ) then
        return true
    endif
    if ( ( GetUnitTypeId(GetTriggerUnit()) == 'e00S' ) ) then
        return true
    endif
    return false
endfunction
