function Trig_HERO_Architect_Recruit_Func014Func001Func013Func001C takes player casterPlayer returns boolean
    if not FF_RacialTier(udg_X_base) then
        return false
    endif
    if ( not ( GetPlayerTechCountSimple('Rhan', casterPlayer) > 0 ) ) then
        return false
    endif
    if ( not Trig_HERO_Architect_Recruit_Func014Func001Func013Func001Func003C() ) then
        return false
    endif
    return true
endfunction
