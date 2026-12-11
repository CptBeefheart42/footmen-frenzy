-- Pub's footmen start the mass from their own bases: with the project setting mass.center_wall off (the default),
-- no footman is held back hidden and paused for the centre wall before the mass. (The simulation has
-- no terrain, so where the footmen stand is left to the real-client e2e suite.)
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
