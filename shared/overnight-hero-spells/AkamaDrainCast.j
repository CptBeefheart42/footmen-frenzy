function AkamaDrainCast takes nothing returns nothing
    local unit caster = GetTriggerUnit()
    local integer i = GetUnitUserData(caster)
    local unit target = GetSpellTargetUnit()
    if GetSpellAbilityId() == 'ALDR' and i > 0 then
        call AkamaDrainClear(caster)
        if GetTriggerEventId() == EVENT_PLAYER_UNIT_SPELL_EFFECT and target != null and IsUnitEnemy(target, GetOwningPlayer(caster)) then
            if GetUnitTypeId(caster) == 'E00Z' then
                set AkamaDrainHero[i] = caster
                set AkamaDrainPulse[i] = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, 'ALDR'), ABILITY_RLF_HIT_POINTS_DRAINED, GetUnitAbilityLevel(caster, 'ALDR') - 1)
                set AkamaDrainWatch[i] = CreateTrigger()
                call TriggerRegisterUnitEvent(AkamaDrainWatch[i], target, EVENT_UNIT_DAMAGING)
                call TriggerRegisterUnitEvent(AkamaDrainWatch[i], target, EVENT_UNIT_DAMAGED)
                call TriggerAddAction(AkamaDrainWatch[i], function AkamaDrainDamage)
            endif
        endif
    endif
    set target = null
    set caster = null
endfunction
