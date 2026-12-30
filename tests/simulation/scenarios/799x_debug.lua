-- Our -debug (projects/799x/addons/50-debug.j) is an anonymous vote: with 4 or more active human players it takes 4
-- different players typing -debug in the first 60 seconds. A player votes once, the tally names nobody, and the
-- modes row then says ffdebug=1, also when the row was written before the vote passed.
local M = require("modes")
local lobby = {}
for i = 1, 5 do lobby[i] = { name = "Voter" .. i .. "#1000" .. i } end
T.lobby(lobby)
T.boot()
T.advance(45)                                  -- the modes are final (AI hero-pick timer) before the vote passes
local before = FF_us_modes

T.chat(1, "-debug")
T.chat(2, "-debug")
T.chat(3, "-debug")
T.chat(2, "-debug")
T.advance(1)
T.check("three different players are not enough, a second vote does not count", function()
    T.ok(not FF_DBG_on, "FF_DBG_on stays off")
    T.eq(FF_DBG_votes, 3, "votes counted")
    T.eq(T.saw(1, "Debug mode vote:|r 3/4"), 1, "everyone sees the tally")
    T.eq(T.saw(2, "you already voted"), 1, "the double vote is refused")
end)

T.chat(4, "-debug")
T.advance(1)
T.check("the fourth player switches debug mode on", function()
    T.ok(FF_DBG_on, "FF_DBG_on")
    T.eq(T.saw(1, "enabled by vote"), 1, "announced")
end)
T.check("the vote is anonymous", function()
    for _, text in ipairs(T.texts(1)) do
        for i = 1, 5 do T.ok(not (text:lower():find("debug", 1, true) and text:find("Voter" .. i, 1, true)), "no voter name in: " .. text) end
    end
end)

T.flush()
T.check("the modes row says ffdebug, before and after the vote", function()
    T.ok(before and before:find("ffdebug=0", 1, true), "ffdebug=0 before")
    T.eq(M.modes().ffdebug, 1, "ffdebug after")
end)
