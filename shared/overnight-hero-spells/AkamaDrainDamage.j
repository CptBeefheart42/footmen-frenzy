function AkamaDrainDamage takes nothing returns nothing
    local unit caster = GetEventDamageSource()
    local integer i = GetUnitUserData(caster)
    local unit target = GetTriggerUnit()
    local unit hero = AkamaDrainHero[i]
    local real amount = GetEventDamage()
    local real hp
    // Two channels can watch the same target. Only its own caster may claim this hit.
    if GetTriggeringTrigger() == AkamaDrainWatch[i] and not BlzGetEventIsAttack() and BlzGetEventDamageType() == DAMAGE_TYPE_MAGIC and BlzGetEventAttackType() == ATTACK_TYPE_NORMAL then
        if GetTriggerEventId() == EVENT_UNIT_DAMAGING then
            // Match the native ALDR pulse before resistance or shields change its size.
            set AkamaDrainTick[i] = RAbsBJ(amount - AkamaDrainPulse[i]) < 0.001 or RAbsBJ(amount - RMinBJ(AkamaDrainPulse[i], GetWidgetLife(target))) < 0.001
        elseif AkamaDrainTick[i] then
            set AkamaDrainTick[i] = false
            set hp = GetWidgetLife(hero)
            if amount > 0.0 and hp > 0.405 and hp < GetUnitState(hero, UNIT_STATE_MAX_LIFE) and IsUnitEnemy(target, GetOwningPlayer(caster)) then
                // Native Life Drain handles the base healing. Add the bonus once.
                call SetWidgetLife(hero, RMinBJ(GetUnitState(hero, UNIT_STATE_MAX_LIFE), hp + 0.20 * RMinBJ(amount, GetWidgetLife(target))))
            endif
        endif
    endif
    set caster = null
    set hero = null
    set target = null
endfunction
