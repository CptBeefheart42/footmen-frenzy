function Trig_HERO_Grim_Ulti_Actions takes nothing returns nothing
    // GetTriggerPlayer() was re-read after every wait, so a second cast in that window sent the
    // heal to the other caster. The slot is resolved once, up front, into a per-thread local.
    local integer pn= GetConvertedPlayerId(GetTriggerPlayer())
    local unit hero= GetTriggerUnit()
    local location pt
    set udg_casting_hero[pn]=hero
    if ( Trig_HERO_Grim_Ulti_Func002C() ) then
        call TriggerSleepAction(0.01)
        set pt=GetUnitLoc(hero)
        set udg_temp_point=pt
        call CreateNUnitsAtLoc(1, 'h01K', Player(PLAYER_NEUTRAL_AGGRESSIVE), pt, bj_UNIT_FACING)
        set udg_dummy=GetLastCreatedUnit()
        call UnitAddAbilityBJ('ANhx', udg_dummy)
        call SetUnitAbilityLevelSwapped('ANhx', udg_dummy, 1)
        call UnitApplyTimedLifeBJ(0.10, 'BTLF', udg_dummy)
        call IssueTargetOrderBJ(udg_dummy, "hex", hero)
        call TriggerSleepAction(GetRandomReal(0.20, 0.30))
        call SetUnitLifePercentBJ(hero, 1.00)
        call RemoveLocation(pt)
    else
        call TriggerSleepAction(GetRandomReal(0.20, 0.50))
        call SetUnitLifePercentBJ(hero, 1.00)
    endif
    set hero=null
    set pt=null
endfunction
