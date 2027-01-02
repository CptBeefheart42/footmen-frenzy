-- A full lobby of a league bot in which everybody saved a vote on pooling: the game starts at once, and once.
local M = require("modes")
local lobby = { [13] = { name = "CoralShark#113567", observer = true } }
for slot = 1, 12 do lobby[slot] = { name = "P" .. slot .. "#1" } end
T.lobby(lobby, 1)
T.putFile("ff-settings.txt", "FFS1;vote.pool=none;vote.heroes=ap")
T.boot()
T.advance(0.5)
for slot = 2, 12 do T.sync(slot, "ffset", "vote.pool=none"); T.sync(slot, "ffset", "vote.heroes=ap") end
T.advance(2)
T.check("the saved votes decide, and nobody is asked", function()
    T.eq(M.starts(), 1, "starts"); T.eq(FFR4NoPool, true, "no pooling")
    for slot = 1, 12 do T.eq(#T.buttons(slot), 0, "open questions of slot " .. slot) end
end)
T.advance(10)
T.check("the heroes are the bot's choice: Single Draft", function() M.checkTaverns("SD") end)
T.pickHeroes(); T.advance(200)
T.check("the game starts once", function() T.eq(M.starts(), 1, "starts"); T.ok(udg_herO[12], "slot 12 has a hero") end)
