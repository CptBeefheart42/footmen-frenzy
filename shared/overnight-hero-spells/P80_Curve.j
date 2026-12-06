function P80_Curve takes real ownLevel, real opposingLevel returns real
    if ownLevel < I2R(P80_MIN_LEVEL) or opposingLevel <= 0.00 then
        return 1.00
    endif
    return 1.00 - RMinBJ(P80_MAX_REDUCTION, RMaxBJ(0.00, ownLevel - opposingLevel - P80_FREE_LEAD) * P80_REDUCTION_PER_LEVEL)
endfunction
