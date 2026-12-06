function InitTrig_Holy_Maiden takes nothing returns nothing
    set gg_trg_Holy_Maiden=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Holy_Maiden, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Holy_Maiden, Condition(function Trig_Holy_Maiden_Conditions))
    call TriggerAddAction(gg_trg_Holy_Maiden, function Trig_Holy_Maiden_Actions)
endfunction
