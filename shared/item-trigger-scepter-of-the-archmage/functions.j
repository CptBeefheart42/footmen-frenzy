function InitTrig_Scepter_of_the_Archmage takes nothing returns nothing
    set gg_trg_Scepter_of_the_Archmage=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Scepter_of_the_Archmage, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Scepter_of_the_Archmage, Condition(function Trig_Scepter_of_the_Archmage_Conditions))
    call TriggerAddAction(gg_trg_Scepter_of_the_Archmage, function Trig_Scepter_of_the_Archmage_Actions)
endfunction
