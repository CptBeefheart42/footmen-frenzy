function FF_HeroRosterCount takes nothing returns integer
    if FF_CFG_HEROES_GUARDIAN then
        return 91
    endif
    return 90
endfunction
