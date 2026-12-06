function AKV_Tick takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer key=GetHandleId(t)
    local unit h=LoadUnitHandle(AKV_Data,key,0)
    local unit source=LoadUnitHandle(AKV_Data,key,1)
    local integer frame=LoadInteger(AKV_Data,key,2)+1
    local integer i=0
    if frame>=75 or GetUnitTypeId(h)==0 or IsUnitType(h,UNIT_TYPE_DEAD) then
        loop
            exitwhen i==4
            call DestroyEffect(LoadEffectHandle(AKV_Data,key,10+i))
            set i=i+1
        endloop
        call RemoveUnit(source)
        call AKV_EndTimer(t)
    else
        call SaveInteger(AKV_Data,key,2,frame)
        call AKV_Pulse(key,h,source,frame)
    endif
    set h=null
    set source=null
    set t=null
endfunction
