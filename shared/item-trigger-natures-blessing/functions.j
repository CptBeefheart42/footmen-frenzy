function InitTrig_Natures_Blessing takes nothing returns nothing
    set gg_trg_Natures_Blessing=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Natures_Blessing, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Natures_Blessing, Condition(function Trig_Natures_Blessing_Conditions))
    call TriggerAddAction(gg_trg_Natures_Blessing, function Trig_Natures_Blessing_Actions)
endfunction
