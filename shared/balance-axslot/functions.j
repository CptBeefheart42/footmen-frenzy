function AXSlot takes integer idx, integer pn returns integer
    local unit b=udg_base[pn]
    local boolean alt=LoadBoolean(AXState,GetHandleId(b),GetUnitTypeId(b))
    set b=null
    if alt then
        if idx==17 or idx==44 then
            return 51
        elseif idx==4 or idx==32 then
            return 52
        elseif idx==1 or idx==34 then
            return 53
        elseif idx==16 or idx==50 then
            return 54
        elseif idx==10 or idx==40 then
            return 55
        endif
    endif
    return idx
endfunction
