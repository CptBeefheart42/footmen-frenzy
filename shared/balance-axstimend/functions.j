function AXStimEnd takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer key=GetHandleId(t)
    local unit u=LoadUnitHandle(AXState,key,0)
    if GetUnitTypeId(u)!=0 then
        call UnitRemoveAbility(u,'AXSp')
        call SetUnitMoveSpeed(u,LoadReal(AXState,key,1))
    endif
    call TimerStart(t,20.,false,function AXStimReady)
    set u=null
    set t=null
endfunction
