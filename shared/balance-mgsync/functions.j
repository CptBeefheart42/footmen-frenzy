function MGSync takes integer pn, player p returns nothing
    local integer rank=IMinBJ(6,GetPlayerTechCount(p,'R004',true))
    local integer i=0
    local unit u
    if rank!=GetPlayerTechCount(p,'RXMg',true) then
        call SetPlayerTechResearched(p,'RXMg',rank)
        loop
            exitwhen i>=BlzGroupGetSize(AXArmy[pn])
            set u=BlzGroupUnitAt(AXArmy[pn],i)
            if GetUnitTypeId(u)=='eXMg' then
                call MGApply(u)
            endif
            set i=i+1
        endloop
        set u=null
    endif
endfunction
