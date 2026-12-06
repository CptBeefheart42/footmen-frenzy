function MGApply takes unit u returns nothing
    local integer lv=IMinBJ(6,GetPlayerTechCount(GetOwningPlayer(u),'R004',true))+1
    call SetUnitAbilityLevel(u,'AXMh',lv)
    call SetUnitAbilityLevel(u,'AXMm',lv)
endfunction
