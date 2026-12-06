function AXStimReady takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer key=GetHandleId(t)
    local unit u=LoadUnitHandle(AXState,key,0)
    call RemoveSavedBoolean(AXState,GetHandleId(u),-1)
    call FlushChildHashtable(AXState,key)
    call DestroyTimer(t)
    set t=null
    set u=null
endfunction
