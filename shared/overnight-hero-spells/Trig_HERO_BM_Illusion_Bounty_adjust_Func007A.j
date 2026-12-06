function Trig_HERO_BM_Illusion_Bounty_adjust_Func007A takes nothing returns nothing
    if ( Trig_HERO_BM_Illusion_Bounty_adjust_Func007Func001C() ) then
        // bounty
        set udg_temp_level=GetUnitLevel(udg_herO[udg_temp_playernumber])
        set udg_temp_int=( 1 + ( 2 * udg_temp_level ) )
        call BlzSetUnitIntegerFieldBJ(GetEnumUnit(), UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, udg_temp_int)
        call BlzSetUnitIntegerFieldBJ(GetEnumUnit(), UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE, 0)
        call BlzSetUnitIntegerFieldBJ(GetEnumUnit(), UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE, 0)
    else
    endif
endfunction
