-- A tied hero vote resolves to Single Draft when the timer expires.
local M = require("modes")
M.boot()
M.pick("pub")

T.check("Public opens the hero vote directly for all active humans", function()
    for _, slot in ipairs({1, 2, 4}) do
        T.eq(#T.buttons(slot), 3, "three hero choices")
    end
end)
M.voteHero(1, "AP")
M.voteHero(2, "SD")
T.check("game waits for slot 4 until the 10 s timer expires", function()
    T.eq(M.starts(), 0, "not started yet with slot 4 unvoted")
end)

local started = M.untilStarted(12)
local gold = T.gold(1)
T.check("vote timer starts the game", function() T.ok(started, "game started") end)
M.checkStart(gold, 100)
T.check("endless colossals in Pub", function()
    T.eq(udg_colossal_on, true, "colossals on")
    T.eq(udg_colossal_max_wave, 0, "endless colossals (0)")
end)
M.checkTaverns("SD")
M.checkPublicPool()
T.flush()
M.checkModes({ colossal = -1, sel = 3, pub = 1, inhouse = 0, pro = 0 })
