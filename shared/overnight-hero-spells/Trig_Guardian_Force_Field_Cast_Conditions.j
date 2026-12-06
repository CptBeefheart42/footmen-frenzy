function Trig_Guardian_Force_Field_Cast_Conditions takes nothing returns boolean
    if ( not ( GetSpellAbilityId() == 'AFg1' ) ) then
        return false
    endif
    return true
endfunction
