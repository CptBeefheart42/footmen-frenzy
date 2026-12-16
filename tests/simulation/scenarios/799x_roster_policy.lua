-- Keep the main roster policy even when a stale offer points at a removed hero.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.check("retired heroes do not enter the draft and Guardian follows the project switch", function()
    for _,code in ipairs({"HOr1", "HGr1"}) do
        local id = T.id(code)
        T.ok(not HeroPick_InPlay(id), "unavailable "..code)
        for team = 1, 4 do
            T.eq(HeroPick_PoolSlot(team, id), 0, "no offer "..code)
        end
    end
    T.eq(HeroPick_InPlay(T.id("H043")), FF_CFG_HEROES_GUARDIAN, "Guardian policy")
end)
