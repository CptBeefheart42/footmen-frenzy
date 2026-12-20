-- Corner shop deathzones, shop perimeter pushback, and forbidden showroom/tavern zones (Solo).
-- req: REQ-BLINK-001 REQ-BLINK-002 REQ-BLINK-003
local M = require("modes")
M.boot()
M.pick("normal")
M.untilStarted(30)
T.advance(2)

local function center(rect)
    return GetRectCenterX(rect), GetRectCenterY(rect)
end

local function spawnHeroAtCenter(slot)
    local u = T.unit(slot, "H005")
    SetUnitPosition(u, 0.0, -256.0)
    return u
end

local CORNERS = {
    { team = 1, owner = 1, enemy = 5, kills = { gg_rct_T1_SHOP_KILL_1, gg_rct_T1_SHOP_KILL_2, gg_rct_T1_SHOP_KILL_3 }, block = gg_rct_T1_SHOP_BLOCK_1 },
    { team = 2, owner = 5, enemy = 1, kills = { gg_rct_T2_SHOP_KILL_1, gg_rct_T2_SHOP_KILL_2, gg_rct_T2_SHOP_KILL_3 }, block = gg_rct_T2_SHOP_BLOCK_1 },
    { team = 3, owner = 8, enemy = 1, kills = { gg_rct_T3_SHOP_KILL_1, gg_rct_T3_SHOP_KILL_2, gg_rct_T3_SHOP_KILL_3 }, block = gg_rct_T3_SHOP_BLOCK_1 },
    { team = 4, owner = 12, enemy = 1, kills = { gg_rct_T4_SHOP_KILL_1, gg_rct_T4_SHOP_KILL_2, gg_rct_T4_SHOP_KILL_3 }, block = gg_rct_T4_SHOP_BLOCK_1 },
}

T.check("Solo owners survive their own corner shop deathzones", function()
    for _, c in ipairs(CORNERS) do
        local own = spawnHeroAtCenter(c.owner)
        UnitAddItemById(own, FourCC("ankh"))
        for i, rect in ipairs(c.kills) do
            local x, y = center(rect)
            SetUnitPosition(own, x, y)
            T.ok(UnitAlive(own), ("T%d owner survives kill rect %d"):format(c.team, i))
            T.ok(UnitHasItemOfTypeBJ(own, FourCC("ankh")), ("T%d owner keeps ankh in kill rect %d"):format(c.team, i))
            SetUnitPosition(own, 0.0, -256.0)
        end
        RemoveUnit(own)
    end
end)

T.check("Solo enemies entering any other corner shop deathzone lose Ankh and die", function()
    for _, c in ipairs(CORNERS) do
        for i, rect in ipairs(c.kills) do
            local enemy = spawnHeroAtCenter(c.enemy)
            UnitAddItemById(enemy, FourCC("ankh"))
            local x, y = center(rect)
            SetUnitPosition(enemy, x, y)
            T.ok(not UnitAlive(enemy), ("enemy killed in T%d kill rect %d"):format(c.team, i))
            T.ok(not UnitHasItemOfTypeBJ(enemy, FourCC("ankh")), ("enemy ankh stripped in T%d kill rect %d"):format(c.team, i))
            RemoveUnit(enemy)
        end
    end
end)

T.check("Solo corner shop perimeter pushes enemies back", function()
    for _, c in ipairs(CORNERS) do
        local bx, by = center(c.block)
        local enemy = spawnHeroAtCenter(c.enemy)
        SetUnitPosition(enemy, bx, by)
        T.ok(UnitAlive(enemy), ("enemy stays alive at T%d shop block"):format(c.team))
        local moved = math.abs(GetUnitX(enemy) - bx) > 1 or math.abs(GetUnitY(enemy) - by) > 1
        T.ok(moved, ("enemy pushed back from T%d shop block"):format(c.team))
        RemoveUnit(enemy)
    end
end)
