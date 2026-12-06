function InitTrig_ITEM_tomes_on_lv18 takes nothing returns nothing
    set gg_trg_ITEM_tomes_on_lv18=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_ITEM_tomes_on_lv18, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_ITEM_tomes_on_lv18, Condition(function Trig_ITEM_tomes_on_lv18_Conditions))
    call TriggerAddAction(gg_trg_ITEM_tomes_on_lv18, function Trig_ITEM_tomes_on_lv18_Actions)
endfunction
