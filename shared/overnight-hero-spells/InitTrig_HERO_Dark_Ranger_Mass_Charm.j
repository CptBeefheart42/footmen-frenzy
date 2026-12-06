function InitTrig_HERO_Dark_Ranger_Mass_Charm takes nothing returns nothing
    set gg_trg_HERO_Dark_Ranger_Mass_Charm=CreateTrigger()
    call DisableTrigger(gg_trg_HERO_Dark_Ranger_Mass_Charm)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_HERO_Dark_Ranger_Mass_Charm, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_HERO_Dark_Ranger_Mass_Charm, Condition(function Trig_HERO_Dark_Ranger_Mass_Charm_Conditions))
    call TriggerAddAction(gg_trg_HERO_Dark_Ranger_Mass_Charm, function Trig_HERO_Dark_Ranger_Mass_Charm_Actions)
endfunction
