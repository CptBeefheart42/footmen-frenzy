function AXOwner takes nothing returns nothing
    local unit u=GetTriggerUnit()
    local integer from=GetPlayerId(GetChangingUnitPrevOwner())+1
    local integer dest=GetPlayerId(GetOwningPlayer(u))+1
    if from>=1 and from<=12 and IsUnitInGroup(u,AXArmy[from]) then
        call GroupRemoveUnit(AXArmy[from],u)
        if dest>=1 and dest<=12 then
            call GroupAddUnit(AXArmy[dest],u)
            if GetUnitTypeId(u)=='eXMg' then
                call MGApply(u)
            endif
        endif
    endif
    set u=null
endfunction
