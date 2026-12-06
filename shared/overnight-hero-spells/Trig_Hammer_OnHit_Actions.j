function Trig_Hammer_OnHit_Actions takes nothing returns nothing
    set udg_MissileDestroy=true
    //                                                                                                     
    call AddSpecialEffectLocBJ(udg_MissilePosition, "Abilities\\Spells\\Other\\Incinerate\\FireLordDeathExplode.mdl")
    call DestroyEffectBJ(GetLastCreatedEffectBJ())
    //                                                                                                     
    call CreateNUnitsAtLoc(1, 'dmmy', udg_MissileOwner, udg_MissilePosition, bj_UNIT_FACING)
    set udg_NS_Dummy=GetLastCreatedUnit()
    call UnitAddAbilityBJ('AHAS', udg_NS_Dummy)
    call UnitApplyTimedLifeBJ(0.20, 'BTLF', udg_NS_Dummy)
    call SetUnitAbilityLevelSwapped('AHAS', udg_NS_Dummy, GetUnitAbilityLevelSwapped('ANSP', udg_MissileSource))
    //                                                                                                     
    // Deals base damage + (0% to 150%) bonus damage based on distance traveled:
    //                                                                                                     
    // Check if the ulti has empowered this hammer:
    if ( Trig_Hammer_OnHit_Func015C() ) then
        // MissileData when empowered by Ulti is equal to Hammer Level + 6 (so at least 7)
        set udg_NS_Damage[0]=udg_NS_Damage[( udg_MissileData - 6 )]
        if ( Trig_Hammer_OnHit_Func015Func005C() ) then
            set udg_NS_Damage[0]=( udg_NS_Damage[0] * ( 1 + ( udg_MissileTravelled / 1150.00 ) ) )
        else
        endif
        set udg_NS_Damage[0]=( udg_NS_Damage[0] + ( udg_HU_Damage_Per_Lvl[GetUnitAbilityLevelSwapped('AHAM', udg_MissileSource)] + 0.00 ) )
    else
        set udg_NS_Damage[0]=udg_NS_Damage[udg_MissileData]
        if ( Trig_Hammer_OnHit_Func015Func003C() ) then
            set udg_NS_Damage[0]=( udg_NS_Damage[0] * ( 1 + ( udg_MissileTravelled / 1150.00 ) ) )
        else
        endif
    endif
    //                                                                                                     
    set bj_wantDestroyGroup=true
    call ForGroupBJ(GetUnitsInRangeOfLocAll(110.00, udg_MissilePosition), function Trig_Hammer_OnHit_Func018A)
endfunction
