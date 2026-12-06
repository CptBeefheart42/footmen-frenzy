function InitTrig_HERO_Blooddancer_Bloodrush_periodic takes nothing returns nothing
    set gg_trg_HERO_Blooddancer_Bloodrush_periodic=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_HERO_Blooddancer_Bloodrush_periodic, 1.00)
    call TriggerAddAction(gg_trg_HERO_Blooddancer_Bloodrush_periodic, function Trig_HERO_Blooddancer_Bloodrush_periodic_Actions)
endfunction
