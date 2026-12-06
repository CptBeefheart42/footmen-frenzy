function InitTrig_Amulet_of_the_Wind takes nothing returns nothing
    set gg_trg_Amulet_of_the_Wind=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amulet_of_the_Wind, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Amulet_of_the_Wind, Condition(function Trig_Amulet_of_the_Wind_Conditions))
    call TriggerAddAction(gg_trg_Amulet_of_the_Wind, function Trig_Amulet_of_the_Wind_Actions)
endfunction
