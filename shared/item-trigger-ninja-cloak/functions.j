function InitTrig_Ninja_Cloak takes nothing returns nothing
    set gg_trg_Ninja_Cloak=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Ninja_Cloak, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Ninja_Cloak, Condition(function Trig_Ninja_Cloak_Conditions))
    call TriggerAddAction(gg_trg_Ninja_Cloak, function Trig_Ninja_Cloak_Actions)
endfunction
