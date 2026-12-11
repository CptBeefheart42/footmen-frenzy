-- Our -debug vote (projects/799x/addons/50-debug.j) is open during the first 60 seconds of the game only: four
-- votes after that switch nothing on.
local lobby = {}
for i = 1, 4 do lobby[i] = { name = "Late" .. i .. "#2000" .. i } end
T.lobby(lobby)
T.boot()
T.advance(61)
for i = 1, 4 do T.chat(i, "-debug") end
T.advance(1)
T.flush()

T.check("votes after 60 seconds are refused", function()
    T.ok(not FF_DBG_on, "FF_DBG_on stays off")
    T.eq(FF_DBG_votes, 0, "no vote counted")
    for i = 1, 4 do T.eq(T.saw(i, "only open during the first 60 seconds"), 1, "slot " .. i .. " is told why") end
    T.eq(require("modes").modes().ffdebug, 0, "ffdebug")
end)
