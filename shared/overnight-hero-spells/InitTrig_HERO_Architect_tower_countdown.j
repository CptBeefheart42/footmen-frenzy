function InitTrig_HERO_Architect_tower_countdown takes nothing returns nothing
    set gg_trg_HERO_Architect_tower_countdown=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_HERO_Architect_tower_countdown, 1.00)
    call TriggerAddAction(gg_trg_HERO_Architect_tower_countdown, function Trig_HERO_Architect_tower_countdown_Actions)
endfunction
