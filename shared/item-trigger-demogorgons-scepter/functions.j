function InitTrig_Demogorgons_Scepter takes nothing returns nothing
    set gg_trg_Demogorgons_Scepter=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Demogorgons_Scepter, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Demogorgons_Scepter, Condition(function Trig_Demogorgons_Scepter_Conditions))
    call TriggerAddAction(gg_trg_Demogorgons_Scepter, function Trig_Demogorgons_Scepter_Actions)
endfunction
