function FFR9_AlchemistBeforeDamage takes nothing returns nothing
    // Refresh before damage can kill the hero, including after morph/reversion.
    call FFR9_ApplyAlchemistBounty(GetTriggerUnit())
endfunction
