function InitTrig_Ice_Claws takes nothing returns nothing
    set gg_trg_Ice_Claws=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Ice_Claws, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Ice_Claws, Condition(function Trig_Ice_Claws_Conditions))
    call TriggerAddAction(gg_trg_Ice_Claws, function Trig_Ice_Claws_Actions)
endfunction
