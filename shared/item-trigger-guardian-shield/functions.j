function InitTrig_Guardian_Shield takes nothing returns nothing
    set gg_trg_Guardian_Shield=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Guardian_Shield, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Guardian_Shield, Condition(function Trig_Guardian_Shield_Conditions))
    call TriggerAddAction(gg_trg_Guardian_Shield, function Trig_Guardian_Shield_Actions)
endfunction
