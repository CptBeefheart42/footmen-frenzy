-- Public with tied/default votes: host picks Public, slot 1 votes Allow Pooling while slot 2 votes No Pool (1-1 tie ->
-- Pooling ON) and hero mode ties SD vs AP (tie -> SD); slot 4 doesn't vote so the 10 s timer resolves it. Verifies
-- per-player immediate progression (slot 1 gets Hero Mode dialog immediately after clicking Pooling, without waiting
-- for slot 2 or slot 4), Pooling ON + PBI inactive, SD taverns, and endless colossals.
local M = require("modes")
M.boot()
M.pick("pub")

T.check("all active humans see Vote 1 (Pooling) immediately", function()
    for _, slot in ipairs({ 1, 2, 4 }) do
        T.eq(#T.buttons(slot), 2, "pooling vote buttons for slot " .. slot)
    end
end)

M.votePool(1, true)
T.check("fast-track: slot 1 immediately sees Vote 2 (Hero Mode) while others still see Vote 1", function()
    T.eq(#T.buttons(1), 3, "hero vote buttons for slot 1")
    T.eq(#T.buttons(2), 2, "slot 2 still on pooling vote")
    T.eq(#T.buttons(4), 2, "slot 4 still on pooling vote")
end)

M.voteHero(1, "AP")
M.votePool(2, false)
M.voteHero(2, "SD")
T.check("game waits for slot 4 until the 10 s timer expires", function()
    T.eq(M.starts(), 0, "not started yet with slot 4 unvoted")
end)

local started = M.untilStarted(12)
local gold = T.gold(1)
T.check("vote timer starts the game", function() T.ok(started, "game started") end)
M.checkStart(gold, 100)
T.check("the end screen names the mode", function() T.eq(FF_EV_ModeName(), "Public game", "mode") end)
T.check("endless colossals in Pub", function()
    T.eq(udg_colossal_on, true, "colossals on")
    T.eq(udg_colossal_max_wave, 0, "endless colossals (0)")
end)
M.checkTaverns("SD")
M.checkPoolAfter230()
T.flush()
M.checkModes({ sel = 3, pub = 1, inhouse = 0, pro = 0, colossal = -1 })
