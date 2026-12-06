function InitTrig_ITEM_Interchange_pickup takes nothing returns nothing
    set gg_trg_ITEM_Interchange_pickup=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_ITEM_Interchange_pickup, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_ITEM_Interchange_pickup, Condition(function Trig_ITEM_Interchange_pickup_Conditions))
    call TriggerAddAction(gg_trg_ITEM_Interchange_pickup, function Trig_ITEM_Interchange_pickup_Actions)
endfunction
