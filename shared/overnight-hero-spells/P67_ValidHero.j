function P67_ValidHero takes unit u returns boolean
    local integer pn
    if u == null or GetUnitTypeId(u) == 0 or not IsUnitType(u, UNIT_TYPE_HERO) or IsUnitIllusion(u) then
        return false
    endif
    set pn = GetPlayerId(GetOwningPlayer(u)) + 1
    if pn < 1 or pn > 12 then
        return false
    endif
    return udg_player_active[pn] and udg_herO[pn] == u
endfunction
