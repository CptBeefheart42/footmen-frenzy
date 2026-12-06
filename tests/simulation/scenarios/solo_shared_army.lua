T.lobby()
T.boot()
T.check("Solo bases use the shared army slots and gold rolls", function()
    Trig_set_spawn_variables_Actions()
    local base = T.unit(1, "e00G")
    udg_base[1] = base
    T.eq(AXSlot(10, 1), 10, "Warlock is the default")
    T.eq(udg_unit_bounty_base[10], 42, "Warlock base gold")
    T.eq(udg_unit_bounty_num_dice[10], 1, "one die")
    T.eq(udg_unit_bounty_dice_sides[10], 3, "three sides")
    for _, pair in ipairs({{17,51},{44,51},{4,52},{32,52},{1,53},{34,53},{16,54},{50,54},{10,55},{40,55}}) do
        SaveBoolean(AXState, GetHandleId(base), GetUnitTypeId(base), true)
        T.eq(AXSlot(pair[1], 1), pair[2], "alternate choice")
        SaveBoolean(AXState, GetHandleId(base), GetUnitTypeId(base), false)
        T.eq(AXSlot(pair[1], 1), pair[1], "normal choice")
    end
    T.eq(udg_unit_bounty_base[17], 36, "Ghoul")
    T.eq(udg_unit_bounty_base[54], 37, "Grunt")
    udg_number_of_spawned_units[1] = 1
    SaveBoolean(AXState, GetHandleId(base), GetUnitTypeId(base), true)
    SoloFootsSpawnForIndex(1,10)
    T.eq(GetUnitTypeId(udg_spawned_unit[1]), FourCC("oXKd"), "Kodo takes the Warlock slot")
end)
