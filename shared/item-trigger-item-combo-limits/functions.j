function InitTrig_ITEM_combo_limits takes nothing returns nothing
    set gg_trg_ITEM_combo_limits=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_ITEM_combo_limits, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddAction(gg_trg_ITEM_combo_limits, function Trig_ITEM_combo_limits_Actions)
endfunction
