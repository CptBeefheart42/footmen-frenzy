function InitTrig_HERO_Blooddancer_Ancient_Ritual takes nothing returns nothing
    set gg_trg_HERO_Blooddancer_Ancient_Ritual=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_HERO_Blooddancer_Ancient_Ritual, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_HERO_Blooddancer_Ancient_Ritual, Condition(function Trig_HERO_Blooddancer_Ancient_Ritual_Conditions))
    call TriggerAddAction(gg_trg_HERO_Blooddancer_Ancient_Ritual, function Trig_HERO_Blooddancer_Ancient_Ritual_Actions)
endfunction
