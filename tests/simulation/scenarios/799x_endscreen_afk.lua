-- A game won before the winners have heroes: the rule for players who are away puts nobody out of the end screen.
local M = require("modes")
M.boot(); M.pick("pub")
T.leave(4)
T.advance(8)
T.check("the end screen is on", function() T.ok(FF_ES_on, "on"); T.eq(#T.events("winner"), 1, "a winner") end)
T.advance(400)
T.check("who stays is not removed for being away", function()
    for slot = 1, 2 do T.eq(T.result(slot), nil, "slot " .. slot) end
end)
T.clickFrame(1, FF_EP_leave); T.advance(0.5)
T.check("and leaves as a winner", function() T.eq(T.result(1), "victory", "slot 1") end)
