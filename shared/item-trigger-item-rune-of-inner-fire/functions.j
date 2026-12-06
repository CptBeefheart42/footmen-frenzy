function InitTrig_ITEM_Rune_of_Inner_Fire takes nothing returns nothing
    set gg_trg_ITEM_Rune_of_Inner_Fire=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_ITEM_Rune_of_Inner_Fire, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_ITEM_Rune_of_Inner_Fire, Condition(function Trig_ITEM_Rune_of_Inner_Fire_Conditions))
    call TriggerAddAction(gg_trg_ITEM_Rune_of_Inner_Fire, function Trig_ITEM_Rune_of_Inner_Fire_Actions)
endfunction
