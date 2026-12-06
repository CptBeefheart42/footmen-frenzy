function InitTrig_HERO_Prison_Wall_countdown takes nothing returns nothing
    set gg_trg_HERO_Prison_Wall_countdown=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_HERO_Prison_Wall_countdown, 1.00)
    call TriggerAddAction(gg_trg_HERO_Prison_Wall_countdown, function Trig_HERO_Prison_Wall_countdown_Actions)
endfunction
