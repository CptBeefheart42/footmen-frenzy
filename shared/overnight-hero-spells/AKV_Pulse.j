function AKV_Pulse takes integer key, unit h, unit source, integer frame returns nothing
    local real x=GetUnitX(h)
    local real y=GetUnitY(h)
    local real z=BlzGetUnitZ(h)
    local real r=LoadReal(AKV_Data,key,4)
    local integer i=0
    local real a
    local effect fx
    call SetUnitX(source,x)
    call SetUnitY(source,y)
    call IssuePointOrder(source,"silence",x,y)
    loop
        exitwhen i==4
        set a=I2R(i)*1.57079633 + I2R(frame)*0.105
        set fx=LoadEffectHandle(AKV_Data,key,10+i)
        call BlzSetSpecialEffectPosition(fx,x+r*Cos(a),y+r*Sin(a),z+35.+12.*Sin(a*2.))
        set i=i+1
    endloop
    set fx=null
endfunction
