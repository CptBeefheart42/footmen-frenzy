function Trig_Axe_OnHit_Actions takes nothing returns nothing
    set udg_MissileDestroy=true
    //                                                                                                     
    call AddSpecialEffectLocBJ(udg_MissilePosition, "Abilities\\Spells\\Other\\Incinerate\\FireLordDeathExplode.mdl")
    call DestroyEffectBJ(GetLastCreatedEffectBJ())
    //                                                                                                     
    call CreateNUnitsAtLoc(1, 'dmmy', udg_MissileOwner, udg_MissilePosition, bj_UNIT_FACING)
    set udg_NS_Dummy_Copy=GetLastCreatedUnit()
    call UnitAddAbilityBJ('A0UF', udg_NS_Dummy_Copy)
    call UnitApplyTimedLifeBJ(0.20, 'BTLF', udg_NS_Dummy_Copy)
    call SetUnitAbilityLevelSwapped('A0UF', udg_NS_Dummy_Copy, GetUnitAbilityLevelSwapped('A0L0', udg_MissileSource))
    //                                                                                                     
    if ( Trig_Axe_OnHit_Func012C() ) then
        // MissileData when empowered by Ulti is equal to Hammer Level + 6 (so at least 7)
        set udg_NS_Damage_Copy[0]=udg_NS_Damage_Copy[( udg_MissileData - 6 )]
        if ( Trig_Axe_OnHit_Func012Func004C() ) then
            set udg_NS_Damage_Copy[0]=( udg_NS_Damage_Copy[0] * ( 1 + ( udg_MissileTravelled / 1100.00 ) ) )
        else
        endif
        set udg_NS_Damage_Copy[0]=( udg_NS_Damage_Copy[0] + ( udg_HU_Damage_Per_Lvl[GetUnitAbilityLevelSwapped('AHAM', udg_MissileSource)] + 0.00 ) )
    else
        set udg_NS_Damage_Copy[0]=udg_NS_Damage_Copy[udg_MissileData]
    endif
    if ( Trig_Axe_OnHit_Func013C() ) then
        set udg_NS_Damage_Copy[0]=( udg_NS_Damage_Copy[0] * ( 1 + ( udg_MissileTravelled / 1100.00 ) ) )
    else
    endif
    // Check if the ulti has empowered this hammer:
    //                                                                                                     
    set bj_wantDestroyGroup=true
    call ForGroupBJ(GetUnitsInRangeOfLocAll(180.00, udg_MissilePosition), function Trig_Axe_OnHit_Func017A)
endfunction
