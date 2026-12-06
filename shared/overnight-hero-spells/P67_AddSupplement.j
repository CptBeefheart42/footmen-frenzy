function P67_AddSupplement takes unit u, real amount, unit victim returns nothing
    local integer pn
    local integer earned
    local real total
    if not P67_ValidHero(u) or amount <= 0.00 then
        return
    endif
    set pn = GetPlayerId(GetOwningPlayer(u)) + 1
    if P67_LastHero[pn] != u then
        set P67_LastHero[pn] = u
        set P67_Remainder[pn] = 0.00
    endif
    // These scripted supplements use SetHeroXP, so native handicap alone
    // cannot slow them. Preserve fractional XP from sharing and scaling.
    set total = P67_Remainder[pn] + amount * P67_HeroRate(u) * 0.01 * P80_Factor(u, victim)
    set earned = R2I(total)
    set P67_Remainder[pn] = total - I2R(earned)
    if earned > 0 then
        call SetHeroXP(u, GetHeroXP(u) + earned, true)
    endif
endfunction
