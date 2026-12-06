function InitTrig_Forked_Fury takes nothing returns nothing
    set gg_trg_Forked_Fury=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Forked_Fury, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Forked_Fury, Condition(function Trig_Forked_Fury_Conditions))
    call TriggerAddAction(gg_trg_Forked_Fury, function Trig_Forked_Fury_Actions)
endfunction
