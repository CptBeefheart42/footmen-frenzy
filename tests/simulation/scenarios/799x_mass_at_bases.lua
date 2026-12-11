-- Pub's footmen spawn at their own base and start the mass from there, as in RC6: with the project setting
-- mass.center_wall off (the default), no footman spawns on the centre wall or is held back hidden and paused there.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)

local function staged(slot)
    local held = 0
    for _, u in ipairs(T.unitsOf(slot, T.footman())) do
        if IsUnitHidden(u) or IsUnitPaused(u) then held = held + 1 end
    end
    return held
end

T.advance(30)
T.check("before the mass: footmen spawn at their bases, none is held for the centre", function()
    T.eq(udg_mass_active, false, "the mass has not begun")
    T.ok(#T.unitsOf(1, T.footman()) > 0, "slot 1 has footmen")
    T.eq(staged(1), 0, "no footman of slot 1 hidden or paused")
    T.eq(F35_MassPoolCount, 0, "no footman staged for the centre")
    for team = 0, 3 do
        T.eq(F35_TeamSpawnSlot[team] or 0, 0, "no centre wall spot used by team " .. team)
    end
    -- A unit created on its base is pushed out of the building, so "at the base" allows a short distance; the
    -- centre wall's spots are farther from every base.
    local bx, by = GetUnitX(udg_base[1]), GetUnitY(udg_base[1])
    for _, u in ipairs(T.unitsOf(1, T.footman())) do
        local d = math.sqrt((GetUnitX(u) - bx) ^ 2 + (GetUnitY(u) - by) ^ 2)
        T.ok(d < 200, string.format("footman spawned %.0f from its base", d))
    end
end)

local waited = 0
while not udg_mass_active and waited < 400 do
    T.advance(1)
    waited = waited + 1
end
T.advance(0.5)
T.check("the centre wall is off in Pub", function()
    T.ok(udg_mass_active, "the mass began")
    T.eq(FF_CFG_MASS_CENTER_WALL, false, "mass.center_wall is off")
    T.eq(F35_MassEnabled(), false, "no centre wall")
    T.eq(F35_MassPoolCount, 0, "no footman staged for the centre")
end)
