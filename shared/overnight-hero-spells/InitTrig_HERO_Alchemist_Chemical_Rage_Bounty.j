function InitTrig_HERO_Alchemist_Chemical_Rage_Bounty takes nothing returns nothing
    local trigger damageTrigger=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(damageTrigger, EVENT_PLAYER_UNIT_DAMAGING)
    call TriggerAddAction(damageTrigger, function FFR9_AlchemistBeforeDamage)
    set damageTrigger=null
    set gg_trg_HERO_Alchemist_Chemical_Rage_Bounty=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_HERO_Alchemist_Chemical_Rage_Bounty, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_HERO_Alchemist_Chemical_Rage_Bounty, Condition(function Trig_HERO_Alchemist_Chemical_Rage_Bounty_Conditions))
    call TriggerAddAction(gg_trg_HERO_Alchemist_Chemical_Rage_Bounty, function Trig_HERO_Alchemist_Chemical_Rage_Bounty_Actions)
endfunction
