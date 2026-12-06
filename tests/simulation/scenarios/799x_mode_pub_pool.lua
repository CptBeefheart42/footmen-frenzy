-- Public where Allow Pooling wins the majority (2-1) and every active human finishes both votes: tests early-finish
-- (starts immediately without waiting for the 10 s timer), PBI off, pooling opening at 230 s, and endless colossals.
local M = require("modes")
M.boot()
M.pick("pub")

M.votePool(1, true); M.voteHero(1, "SD")
M.votePool(2, true); M.voteHero(2, "SD")
M.votePool(4, false); M.voteHero(4, "SD")
local gold = T.gold(1)

T.check("early-finish: game starts immediately once all active humans have voted", function()
    T.eq(M.starts(), 1, "started without waiting for 10 s timer")
end)
M.checkStart(gold, 100)
T.check("endless colossals in Pub", function()
    T.eq(udg_colossal_on, true, "colossals on")
    T.eq(udg_colossal_max_wave, 0, "endless colossals (0)")
end)
M.checkTaverns("SD")
M.checkPoolAfter230()
T.flush()
M.checkModes({ colossal = -1, sel = 3, pub = 1, inhouse = 0, pro = 0 })
