-- Our -debug (projects/799x/addons/50-debug.j) in a test lobby of fewer than 4 active human players: one vote in the
-- first 60 seconds is enough.
local lobby = { [1] = { name = "Tester#30001" }, [2] = { name = "Helper#30002" } }
T.lobby(lobby)
T.boot()
T.advance(30)
T.chat(2, "-debug")
T.advance(1)

T.check("one vote switches debug mode on with two human players", function()
    T.ok(FF_DBG_on, "FF_DBG_on")
    T.eq(FF_DBG_votes, 1, "votes counted")
end)
