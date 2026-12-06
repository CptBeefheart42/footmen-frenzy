function P80_TeamLevel takes integer team returns real
    local integer pn = 1
    local integer count = 0
    local real total = 0.00
    if team < 1 or team > 4 then
        return 0.00
    endif
    loop
        exitwhen pn > 12
        // Dead heroes count: dying must not lower the team's protection baseline.
        if udg_teamnumber[pn] == team and P67_ValidHero(udg_herO[pn]) then
            set total = total + P79_FractionalLevel(udg_herO[pn])
            set count = count + 1
        endif
        set pn = pn + 1
    endloop
    if count == 0 then
        return 0.00
    endif
    return total / I2R(count)
endfunction
