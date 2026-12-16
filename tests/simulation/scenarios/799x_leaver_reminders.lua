local M = require("modes")
M.boot()
M.startPub(true, "SD")
T.advance(2)
LGOLD_Watch(2)
LGOLD_Sweep()
T.check("a pooling game points to the bar once", function()
    T.ok(T.saw(1, "Leaver Gold") > 0, "pooling hint")
    T.ok(not LGOLD_active[2], "one notice")
end)
FFR4NoPool = true
LGOLD_Watch(2)
LGOLD_Sweep()
T.check("a live no-pool base stays watched", function()
    T.ok(LGOLD_active[2], "still watching")
end)
local base = udg_base[2]
local corpse = T.unit(2, "hfoo")
T.kill(corpse, T.unit(4, "hfoo"))
udg_base[2] = corpse
-- A retained handle can report positive life after death.
local life = GetWidgetLife
GetWidgetLife = function(u) if u == corpse then return 5 end return life(u) end
LGOLD_Sweep()
T.check("a dead handle stops reminders before it is cleared", function()
    T.ok(not LGOLD_active[2], "watch stopped")
end)
GetWidgetLife = life
udg_base[2] = base
