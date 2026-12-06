function P79_FractionalLevel takes unit u returns real
    local integer level = GetHeroLevel(u)
    local integer lower = P79_LevelXP(level)
    local integer upper = P79_LevelXP(level + 1)
    return I2R(level) + RMaxBJ(0.00, RMinBJ(1.00, I2R(GetHeroXP(u) - lower) / I2R(upper - lower)))
endfunction
