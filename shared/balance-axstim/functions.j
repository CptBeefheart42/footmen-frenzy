function AXStim takes nothing returns nothing
    local unit u=GetAttacker()
    local timer t
    local integer key
    if GetUnitTypeId(u)=='hXMr' and IsUnitEnemy(GetTriggerUnit(),GetOwningPlayer(u)) and GetWidgetLife(u)>100.405 and not LoadBoolean(AXState,GetHandleId(u),-1) then
        set t=CreateTimer()
        set key=GetHandleId(t)
        call SaveBoolean(AXState,GetHandleId(u),-1,true)
        call SaveUnitHandle(AXState,key,0,u)
        call SaveReal(AXState,key,1,GetUnitMoveSpeed(u))
        call SetWidgetLife(u,GetWidgetLife(u)-100.)
        call SetUnitMoveSpeed(u,435.)
        call UnitAddAbility(u,'AXSp')
        call BlzStartUnitAbilityCooldown(u,'AXSt',30.)
        call TimerStart(t,10.,false,function AXStimEnd)
        set t=null
    endif
    set u=null
endfunction
