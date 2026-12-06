function InitTrig_Chaos_Cloak takes nothing returns nothing
    set gg_trg_Chaos_Cloak=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Chaos_Cloak, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Chaos_Cloak, Condition(function Trig_Chaos_Cloak_Conditions))
    call TriggerAddAction(gg_trg_Chaos_Cloak, function Trig_Chaos_Cloak_Actions)
endfunction
