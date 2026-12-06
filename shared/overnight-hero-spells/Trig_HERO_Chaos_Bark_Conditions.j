function Trig_HERO_Chaos_Bark_Conditions takes nothing returns boolean
    if ( not ( GetSpellAbilityId() == 'A0C9' ) ) then
        return false
    endif
    return true
endfunction
