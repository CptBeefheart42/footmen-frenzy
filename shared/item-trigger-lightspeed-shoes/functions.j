function InitTrig_LightSpeed_Shoes takes nothing returns nothing
    set gg_trg_LightSpeed_Shoes=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_LightSpeed_Shoes, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_LightSpeed_Shoes, Condition(function Trig_LightSpeed_Shoes_Conditions))
    call TriggerAddAction(gg_trg_LightSpeed_Shoes, function Trig_LightSpeed_Shoes_Actions)
endfunction
