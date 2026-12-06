function P80_Factor takes unit hero, unit victim returns real
    local integer pn
    local real baseline
    if not P67_Enabled() or not P67_ValidHero(hero) or victim == null then
        return 1.00
    endif
    set pn = GetPlayerId(GetOwningPlayer(victim)) + 1
    if pn < 1 or pn > 12 or not IsUnitEnemy(victim, GetOwningPlayer(hero)) or IsUnitType(victim, UNIT_TYPE_STRUCTURE) then
        return 1.00
    endif
    set baseline = P80_TeamLevel(udg_teamnumber[pn])
    if baseline <= 0.00 then
        return 1.00
    endif
    if IsUnitType(victim, UNIT_TYPE_HERO) then
        set baseline = RMaxBJ(baseline, P79_FractionalLevel(victim))
    endif
    return P80_Curve(P79_FractionalLevel(hero), baseline)
endfunction
