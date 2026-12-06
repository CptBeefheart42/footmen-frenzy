function InitTrig_Druids_Amulet takes nothing returns nothing
    set gg_trg_Druids_Amulet=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Druids_Amulet, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Druids_Amulet, Condition(function Trig_Druids_Amulet_Conditions))
    call TriggerAddAction(gg_trg_Druids_Amulet, function Trig_Druids_Amulet_Actions)
endfunction
