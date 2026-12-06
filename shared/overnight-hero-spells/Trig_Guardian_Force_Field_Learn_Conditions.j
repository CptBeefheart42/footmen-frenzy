function Trig_Guardian_Force_Field_Learn_Conditions takes nothing returns boolean
    if ( not ( GetLearnedSkillBJ() == 'AFg1' ) ) then
        return false
    endif
    if ( not ( GetLearnedSkillLevel() == 1 ) ) then
        return false
    endif
    return true
endfunction
