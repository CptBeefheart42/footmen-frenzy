function InitTrig_miRaculix_Amulett takes nothing returns nothing
    set gg_trg_miRaculix_Amulett=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_miRaculix_Amulett, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_miRaculix_Amulett, Condition(function Trig_miRaculix_Amulett_Conditions))
    call TriggerAddAction(gg_trg_miRaculix_Amulett, function Trig_miRaculix_Amulett_Actions)
endfunction
