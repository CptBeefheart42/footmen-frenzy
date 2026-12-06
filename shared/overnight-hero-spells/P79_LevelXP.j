function P79_LevelXP takes integer level returns integer
    if level <= 1 then
        return 0
    endif
    return 50 * level * (level + 1) - 100
endfunction
