function InitTrig_Upgrades_level takes nothing returns nothing
    set gg_trg_Upgrades_level=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Upgrades_level, EVENT_PLAYER_UNIT_RESEARCH_FINISH)
    call TriggerAddCondition(gg_trg_Upgrades_level, Condition(function Trig_Upgrades_level_Conditions))
    call TriggerAddAction(gg_trg_Upgrades_level, function Trig_Upgrades_level_Actions)
endfunction
