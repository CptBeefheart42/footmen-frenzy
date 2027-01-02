-- project.json without the end screen ("end_screen", "on"): the game ends with the map's own windows after 20 seconds, for
-- everybody and with one winner in the result, whatever the players chose in the settings.
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)
T.sync(2, "ffset", "endscreen.show=off")
T.kill(udg_base[4], T.unitsOf(1, T.footman())[1])
T.advance(10)
T.check("no end screen", function()
    T.ok(not FF_ES_on and not FF_ES_stays, "off"); T.ok(T.saw(1, "Game ends in 30 seconds") > 0, "the map says when the game ends")
    T.eq(T.result(2), nil, "nobody is sent out early")
end)
T.advance(15)
T.check("the map's windows end the game", function()
    T.eq(T.result(1), "victory", "slot 1"); T.eq(T.result(2), "victory", "slot 2"); T.eq(T.result(4), "defeat", "slot 4")
    T.eq(#T.events("winner"), 1, "winner rows"); T.eq(#T.events("gameend"), 1, "gameend rows")
end)
