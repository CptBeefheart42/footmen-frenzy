function AXUnlockProduction takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer k=GetHandleId(t)
    local unit b=LoadUnitHandle(AXState,k,0)
    call RemoveSavedHandle(AXState,GetHandleId(b),-60)
    call FlushChildHashtable(AXState,k)
    call DestroyTimer(t)
    set b=null
    set t=null
endfunction
