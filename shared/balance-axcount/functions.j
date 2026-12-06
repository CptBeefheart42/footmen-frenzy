function AXCount takes integer pn returns integer
    local group g=AXArmy[pn]
    local integer i=BlzGroupGetSize(g)-1
    local unit u
    loop
        exitwhen i<0
        set u=BlzGroupUnitAt(g,i)
        if GetUnitTypeId(u)==0 or GetWidgetLife(u)<=0.405 or GetOwningPlayer(u)!=Player(pn-1) then
            call GroupRemoveUnit(g,u)
        endif
        set i=i-1
    endloop
    set i=BlzGroupGetSize(g)
    set u=null
    set g=null
    return i
endfunction
