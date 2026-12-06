function AKV_Landed takes nothing returns nothing
    local timer t=GetExpiredTimer()
    local integer key=GetHandleId(t)
    local unit h=LoadUnitHandle(AKV_Data,key,2)
    local player p
    local real x
    local real y
    local fogmodifier fog
    local unit eye
    if GetUnitTypeId(h)!=0 then
        set p=GetOwningPlayer(h)
        set x=GetUnitX(h)
        set y=GetUnitY(h)
        set fog=CreateFogModifierRadius(p,FOG_OF_WAR_VISIBLE,x,y,562.5,true,false)
        set eye=CreateUnit(p,'hkRv',x,y,0.)
        call FogModifierStart(fog)
        call SaveFogModifierHandle(AKV_Data,key,0,fog)
        call SaveUnitHandle(AKV_Data,key,1,eye)
        call TimerStart(t,2.,false,function AKV_FogEnd)
    else
        call AKV_EndTimer(t)
    endif
    set p=null
    set fog=null
    set eye=null
    set h=null
    set t=null
endfunction
