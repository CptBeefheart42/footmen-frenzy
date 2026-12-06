function InitTrig_Fist_of_the_Titans takes nothing returns nothing
    set gg_trg_Fist_of_the_Titans=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Fist_of_the_Titans, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Fist_of_the_Titans, Condition(function Trig_Fist_of_the_Titans_Conditions))
    call TriggerAddAction(gg_trg_Fist_of_the_Titans, function Trig_Fist_of_the_Titans_Actions)
endfunction
