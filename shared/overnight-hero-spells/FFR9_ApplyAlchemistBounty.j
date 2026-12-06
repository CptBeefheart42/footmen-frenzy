function FFR9_ApplyAlchemistBounty takes unit u returns nothing
    if u == null or not IsUnitType(u, UNIT_TYPE_HERO) or GetUnitAbilityLevel(u, 'ANcr') == 0 then
        return
    endif
    call BlzSetUnitIntegerField(u, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, udg_hero_bounty_base[GetHeroLevel(u)])
    call BlzSetUnitIntegerField(u, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE, 0)
    call BlzSetUnitIntegerField(u, UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE, 0)
endfunction
