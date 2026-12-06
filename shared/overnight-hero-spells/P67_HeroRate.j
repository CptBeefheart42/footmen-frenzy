function P67_HeroRate takes unit u returns real
    local integer pn = GetPlayerId(GetOwningPlayer(u)) + 1
    // Keep the existing anti-cheat XP penalty authoritative.
    if udg_maphack[pn] then
        return 25.00
    endif
    return P78_Rate(GetHeroLevel(u), GetHeroXP(u), P78_Reached10, P67_Rate(GetHeroLevel(u), P67_Reached4, P67_Reached6, P67_MassEnded, P67_FirstColo))
endfunction
