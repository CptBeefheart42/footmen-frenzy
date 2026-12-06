function AXInit takes nothing returns nothing
    local integer i=1
    local trigger t=CreateTrigger()
    local trigger o=CreateTrigger()
    local trigger s=CreateTrigger()
    set AXState=InitHashtable()
    loop
        exitwhen i>12
        set AXArmy[i]=CreateGroup()
        set i=i+1
    endloop
    call TriggerRegisterAnyUnitEventBJ(t,EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddAction(t,function AXSwitch)
    call TriggerRegisterAnyUnitEventBJ(o,EVENT_PLAYER_UNIT_CHANGE_OWNER)
    call TriggerAddAction(o,function AXOwner)
    call TriggerRegisterAnyUnitEventBJ(s,EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddAction(s,function AXStim)
    call TimerStart(CreateTimer(),0.50,true,function AXFood)
    set t=null
    set o=null
    set s=null
endfunction
