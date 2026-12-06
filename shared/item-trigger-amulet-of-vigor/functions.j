function InitTrig_Amulet_of_Vigor takes nothing returns nothing
    set gg_trg_Amulet_of_Vigor=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amulet_of_Vigor, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Amulet_of_Vigor, Condition(function Trig_Amulet_of_Vigor_Conditions))
    call TriggerAddAction(gg_trg_Amulet_of_Vigor, function Trig_Amulet_of_Vigor_Actions)
endfunction
