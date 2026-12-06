function P67_Rate takes integer level, boolean reached4, boolean reached6, boolean massEnded, boolean firstColo returns real
    if level >= 7 then
        return P67_POST7_RATE
    endif
    if firstColo or (level < 4 and reached4) then
        return P67_CATCHUP_RATE
    endif
    if level < 6 and (massEnded or reached6) then
        return P67_APPROACH6_RATE
    endif
    return 100.00
endfunction
