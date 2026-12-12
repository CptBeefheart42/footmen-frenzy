-- Public All Pick with the per-player taverns setting: All Pick keeps its nine shared taverns in the tavern area
-- (every enabled hero at once, no paging), and a hero bought there stays on offer for everyone.
local M = require("modes")
M.boot()
M.startPub(false, "AP")

M.checkTaverns("AP")
T.advance(0.5)
T.check("All Pick: per-player taverns do not apply, a bought hero stays on offer", function()
    for slot = 5, 16 do T.ok(Tavern_HeroShop[slot] == nil, "no per-player tavern " .. slot) end
    T.ok(udg_herO[1] ~= nil, "slot 1 has a hero")
    local hero = GetUnitTypeId(udg_herO[1])
    local offered = false
    for i = 13, 21 do offered = offered or M.sells(udg_real_shop[i], string.pack(">I4", hero)) end
    T.ok(offered, "the hero is still for sale")
    T.ok(Tavern_Wisp[2] ~= nil, "slot 2 still has its buyer")
    T.eq(Tavern_Wisp[1], nil, "slot 1's buyer is gone")
end)
T.advance(20)
T.flush()
M.checkModes({ sel = 2, pub = 1 })
