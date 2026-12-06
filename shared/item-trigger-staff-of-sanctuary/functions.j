function InitTrig_Staff_of_Sanctuary takes nothing returns nothing
    set gg_trg_Staff_of_Sanctuary=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Staff_of_Sanctuary, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Staff_of_Sanctuary, Condition(function Trig_Staff_of_Sanctuary_Conditions))
    call TriggerAddAction(gg_trg_Staff_of_Sanctuary, function Trig_Staff_of_Sanctuary_Actions)
endfunction
