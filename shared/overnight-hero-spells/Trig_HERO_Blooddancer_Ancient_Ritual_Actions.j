function Trig_HERO_Blooddancer_Ancient_Ritual_Actions takes nothing returns nothing
    set udg_temp_unit=GetTriggerUnit()
    set udg_abilitylevel=GetUnitAbilityLevelSwapped(GetSpellAbilityId(), udg_temp_unit)
    set udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]=GetTriggerUnit()
    if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004C() ) then
        call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 100.00 ))
    else
        if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004Func002C() ) then
            call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 200.00 ))
        else
            if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004Func002Func002C() ) then
                call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 250.00 ))
            else
                if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004Func002Func002Func002C() ) then
                    call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 300.00 ))
                else
                    if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004Func002Func002Func002Func002C() ) then
                        call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 350.00 ))
                    else
                        if ( Trig_HERO_Blooddancer_Ancient_Ritual_Func004Func002Func002Func002Func002Func002C() ) then
                            call SetUnitLifeBJ(udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_casting_hero[GetConvertedPlayerId(GetTriggerPlayer())]) - 400.00 ))
                        else
                            call DoNothing()
                        endif
                    endif
                endif
            endif
        endif
    endif
endfunction
