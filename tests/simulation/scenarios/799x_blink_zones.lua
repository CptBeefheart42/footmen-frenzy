-- Corner shop deathzones, shop perimeter pushback, forbidden tavern/showroom zones, and air blocker (9v3).
-- req: REQ-BLINK-001 REQ-BLINK-002 REQ-BLINK-003 REQ-BLINK-005
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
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
    { team = 1, owner = 1, ally = 2, enemy = 4, kills = { gg_rct_T1_SHOP_KILL_1, gg_rct_T1_SHOP_KILL_2, gg_rct_T1_SHOP_KILL_3 }, block = gg_rct_T1_SHOP_BLOCK_1 },
    { team = 2, owner = 4, ally = 5, enemy = 1, kills = { gg_rct_T2_SHOP_KILL_1, gg_rct_T2_SHOP_KILL_2, gg_rct_T2_SHOP_KILL_3 }, block = gg_rct_T2_SHOP_BLOCK_1 },
    { team = 3, owner = 7, ally = 8, enemy = 1, kills = { gg_rct_T3_SHOP_KILL_1, gg_rct_T3_SHOP_KILL_2, gg_rct_T3_SHOP_KILL_3 }, block = gg_rct_T3_SHOP_BLOCK_1 },
    { team = 4, owner = 10, ally = 11, enemy = 1, kills = { gg_rct_T4_SHOP_KILL_1, gg_rct_T4_SHOP_KILL_2, gg_rct_T4_SHOP_KILL_3 }, block = gg_rct_T4_SHOP_BLOCK_1 },
}

T.check("own team and allies can enter their own corner shop deathzones safely", function()
    for _, c in ipairs(CORNERS) do
        local own = spawnHeroAtCenter(c.owner)
        local ally = spawnHeroAtCenter(c.ally)
        UnitAddItemById(own, FourCC("ankh"))
        for i, rect in ipairs(c.kills) do
            local x, y = center(rect)
            SetUnitPosition(own, x, y)
            SetUnitPosition(ally, x, y)
            T.ok(UnitAlive(own), ("T%d owner survives kill rect %d"):format(c.team, i))
            T.ok(UnitHasItemOfTypeBJ(own, FourCC("ankh")), ("T%d owner keeps ankh in kill rect %d"):format(c.team, i))
            T.ok(UnitAlive(ally), ("T%d ally survives kill rect %d"):format(c.team, i))
            SetUnitPosition(own, 0.0, -256.0)
            SetUnitPosition(ally, 0.0, -256.0)
        end
        RemoveUnit(own)
        RemoveUnit(ally)
    end
end)

T.check("enemies entering any team's corner shop deathzone lose Ankh and die", function()
    for _, c in ipairs(CORNERS) do
        for i, rect in ipairs(c.kills) do
            local enemy = spawnHeroAtCenter(c.enemy)
            UnitAddItemById(enemy, FourCC("ankh"))
            T.ok(UnitHasItemOfTypeBJ(enemy, FourCC("ankh")), "enemy starts with ankh")
            local x, y = center(rect)
            SetUnitPosition(enemy, x, y)
            T.ok(not UnitAlive(enemy), ("enemy killed in T%d kill rect %d"):format(c.team, i))
            T.ok(not UnitHasItemOfTypeBJ(enemy, FourCC("ankh")), ("enemy ankh stripped in T%d kill rect %d"):format(c.team, i))
            RemoveUnit(enemy)
        end
    end
end)

T.check("corner shop perimeter pushes enemies back while allowing allies", function()
    for _, c in ipairs(CORNERS) do
        local bx, by = center(c.block)
        local own = spawnHeroAtCenter(c.owner)
        SetUnitPosition(own, bx, by)
        T.eq(math.floor(GetUnitX(own) + 0.5), math.floor(bx + 0.5), ("T%d owner not pushed x"):format(c.team))
        T.eq(math.floor(GetUnitY(own) + 0.5), math.floor(by + 0.5), ("T%d owner not pushed y"):format(c.team))
        RemoveUnit(own)

        local enemy = spawnHeroAtCenter(c.enemy)
        SetUnitPosition(enemy, bx, by)
        T.ok(UnitAlive(enemy), ("enemy stays alive at T%d shop block"):format(c.team))
        local moved = math.abs(GetUnitX(enemy) - bx) > 1 or math.abs(GetUnitY(enemy) - by) > 1
        T.ok(moved, ("enemy pushed back from T%d shop block"):format(c.team))
        RemoveUnit(enemy)
    end
end)

T.check("Phoenixblock pushes phoenix units east", function()
    local px, py = center(gg_rct_Phoenixblock)
    local phx = T.unit(1, "h01W")
    SetUnitPosition(phx, 0.0, -256.0)
    SetUnitPosition(phx, px, py)
    T.ok(GetUnitX(phx) > px + 20, "phoenix pushed +30 east out of Phoenixblock")
    RemoveUnit(phx)
end)

-- Advance past Mass START (90s) + Mass END (148.5s -> ~239s total) so move_unit_hero_showroom is enabled.
T.advance(250)

T.check("forbidden Showroom and Tavern areas kill any hero or unit entering after mass", function()
    for name, rect in pairs({ HEROshowroom = gg_rct_HEROshowroom, TAVERN_AREA = gg_rct_TAVERN_AREA }) do
        local rx, ry = center(rect)
        local hero = spawnHeroAtCenter(1)
        SetUnitPosition(hero, rx, ry)
        T.ok(not UnitAlive(hero), ("hero killed when entering %s"):format(name))
        local sx = GetStartLocationX(GetPlayerStartLocation(Player(0)))
        local sy = GetStartLocationY(GetPlayerStartLocation(Player(0)))
        T.ok(math.abs(GetUnitX(hero) - sx) < 5 and math.abs(GetUnitY(hero) - sy) < 5,
            ("hero teleported to start location on entering %s"):format(name))
        RemoveUnit(hero)

        local foot = T.unit(1, T.footman())
        SetUnitPosition(foot, 0.0, -256.0)
        SetUnitPosition(foot, rx, ry)
        T.ok(not UnitAlive(foot), ("non-hero unit killed when entering %s"):format(name))
        RemoveUnit(foot)
    end
end)
