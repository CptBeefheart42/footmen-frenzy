function InitTrig_Night_Terror takes nothing returns nothing
    set gg_trg_Night_Terror=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Night_Terror, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Night_Terror, Condition(function Trig_Night_Terror_Conditions))
    call TriggerAddAction(gg_trg_Night_Terror, function Trig_Night_Terror_Actions)
endfunction
