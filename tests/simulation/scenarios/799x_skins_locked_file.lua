-- The skins file is there, but can't be read while the game starts (another program holds it, a slow disk).
local M = require("modes")
local OWNER = 1
local lobby = T.defaultLobby()
lobby[OWNER].name = "RJE#11113"
local FILE = "FFK1;H04T=2;H9ZZ=2|5"
T.putFile("ff-skins.txt", FILE)
T.filesUnreadable()
M.boot(lobby)
T.advance(5)
local function own(code) return FF_SK_Chosen(OWNER, FF_SK_HeroNamed(code), 1) end
T.check("without the file the heroes wear nothing, and nothing is written over it", function()
    T.eq(own("H04T"), 0, "Zeus"); T.eq(T.saved("ff-skins.txt"), FILE, "the file")
end)

T.filesUnreadable(false)
FF_SH_Set(FF_SO_Find("pool.menu"), "on"); T.advance(2)
T.check("the next save reads it, and its skins count in every game", function()
    T.eq(table.concat(T.sent("ffskin"), "#"), "H04T=2;", "sent"); T.eq(own("H04T"), 2, "Zeus")
    T.eq(T.saved("ff-skins.txt"), FILE, "the file")
end)
FF_SF_Choose(FF_SK_HeroNamed("H005"), FF_SK_Find(1, 2)); T.advance(2)
T.check("and a skin chosen after that keeps the others", function()
    T.eq(T.saved("ff-skins.txt"), "FFK1;H005=2;H04T=2;H9ZZ=2|5", "the file")
end)
