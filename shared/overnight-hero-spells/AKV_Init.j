function AKV_Init takes nothing returns nothing
    local trigger t=CreateTrigger()
    set AKV_Data=InitHashtable()
    call TriggerRegisterAnyUnitEventBJ(t,EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddAction(t,function AKV_Cast)
    set t=null
endfunction
