function InitTrig_Rune_of_AMS takes nothing returns nothing
    set gg_trg_Rune_of_AMS=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Rune_of_AMS, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Rune_of_AMS, Condition(function Trig_Rune_of_AMS_Conditions))
    call TriggerAddAction(gg_trg_Rune_of_AMS, function Trig_Rune_of_AMS_Actions)
endfunction
