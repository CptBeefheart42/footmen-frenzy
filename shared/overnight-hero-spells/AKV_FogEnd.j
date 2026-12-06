function AKV_FogEnd takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer key=GetHandleId(t)
    local fogmodifier fog=LoadFogModifierHandle(AKV_Data,key,0)
    local unit eye=LoadUnitHandle(AKV_Data,key,1)
    call FogModifierStop(fog)
    call DestroyFogModifier(fog)
    call RemoveUnit(eye)
    call AKV_EndTimer(t)
    set eye=null
    set fog=null
    set t=null
endfunction
