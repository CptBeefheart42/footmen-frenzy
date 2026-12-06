function InitTrig_Ring_of_Superiority takes nothing returns nothing
    set gg_trg_Ring_of_Superiority=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Ring_of_Superiority, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Ring_of_Superiority, Condition(function Trig_Ring_of_Superiority_Conditions))
    call TriggerAddAction(gg_trg_Ring_of_Superiority, function Trig_Ring_of_Superiority_Actions)
endfunction
