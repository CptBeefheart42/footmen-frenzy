function InitTrig_HERO_Chaos_Bark takes nothing returns nothing
    set gg_trg_HERO_Chaos_Bark=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_HERO_Chaos_Bark, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_HERO_Chaos_Bark, Condition(function Trig_HERO_Chaos_Bark_Conditions))
    call TriggerAddAction(gg_trg_HERO_Chaos_Bark, function Trig_HERO_Chaos_Bark_Actions)
endfunction
