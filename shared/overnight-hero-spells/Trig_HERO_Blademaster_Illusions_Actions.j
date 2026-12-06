function Trig_HERO_Blademaster_Illusions_Actions takes nothing returns nothing
    if ( Trig_HERO_Blademaster_Illusions_Func001C() ) then
        set udg_temp_playernumber=GetConvertedPlayerId(GetOwningPlayer(GetKillingUnitBJ()))
        set udg_temp_level=GetUnitLevel(udg_herO[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))])
        set udg_abilitylevel=GetUnitAbilityLevelSwapped('A041', udg_herO[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))])
        set udg_temp_int=( 15 + ( 1 * udg_temp_level ) )
        if P67_Enabled() then
            call P67_AddSupplement(udg_herO[udg_temp_playernumber], I2R(udg_temp_int), GetDyingUnit())
        else
            call AddHeroXPSwapped(udg_temp_int, udg_herO[udg_temp_playernumber], true)
        endif
    else
        call DoNothing()
    endif
endfunction
