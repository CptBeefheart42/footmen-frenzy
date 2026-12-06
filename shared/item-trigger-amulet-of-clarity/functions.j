function InitTrig_Amulet_of_Clarity takes nothing returns nothing
    set gg_trg_Amulet_of_Clarity=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amulet_of_Clarity, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Amulet_of_Clarity, Condition(function Trig_Amulet_of_Clarity_Conditions))
    call TriggerAddAction(gg_trg_Amulet_of_Clarity, function Trig_Amulet_of_Clarity_Actions)
endfunction
