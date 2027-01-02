-- The file with the heroes' own skins (52d-skins-store.j): read at the start, sent to every game, kept whole for other
-- releases, and written only after a change.
local M = require("modes")
local OWNER = 1
local lobby = T.defaultLobby()
lobby[OWNER].name = "(EFL)RJE#11113"
-- the last rows: a hero of a later release, one with a skin of a later release, no row at all, and a hero with no number
local LATER = ";H9ZZ=2|5;H008=77;broken;H00A=x"
local FILE = "FFK1;H04T=2|14|3;H005=0" .. LATER
T.putFile("ff-skins.txt", FILE)
M.boot(lobby)
T.advance(3)
local function own(code, kind) return FF_SK_Chosen(OWNER, FF_SK_HeroNamed(code), kind or 1) end

T.check("the sets of the file count in every game from the start", function()
    T.eq(table.concat(T.sent("ffskin"), "#"), "H005=0;H008=77;H04T=2|14|3;", "sent at once")
    T.eq(FF_SK_ownSets[OWNER], 3, "heroes with their own skins")
    T.eq(own("H04T"), 2, "Zeus")
    T.eq(#T.worn(T.unit(OWNER, "H04T")), 0, "nothing before the next look")
    T.advance(0.5)
    T.eq(FF_SK_Worn(OWNER, FF_SK_HeroNamed("H008"), 1), 0, "a skin this map does not have is none")
    T.eq(T.saved("ff-skins.txt"), FILE, "nothing is written without a change")
end)

T.check("a change keeps what only other releases know", function()
    FF_SF_Choose(FF_SK_HeroNamed("H005"), FF_SK_Find(1, 2))
    FF_SF_Choose(FF_SK_HeroNamed("H04T"), FF_SK_Find(1, 0))
    T.advance(2)
    T.eq(T.saved("ff-skins.txt"), "FFK1;H005=2;H008=77;H04T=0|14|3;H9ZZ=2|5;H00A=x", "the file")
    T.eq(own("H005") * 10 + own("H04T"), 20, "in the game")
end)

T.check("every hero with its own set of five kinds fits into the file and into messages the game can send", function()
    FF_SK_kinds = 5
    for n = 1, FF_SK_heroes do FF_SF_kept[n], FF_SF_now[n] = "99|99|99|99|99", "99|99|99|99|99" end
    T.ok(#FF_SF_Text() <= FF_SS_ROOM, "characters: " .. #FF_SF_Text())
    local before = #T.sent("ffskin")
    FF_SF_SendAll()
    local sent, rows = T.sent("ffskin"), 0
    for i = before + 1, #sent do
        T.ok(#sent[i] <= 255, "message of " .. #sent[i])
        for _ in sent[i]:gmatch("=") do rows = rows + 1 end
    end
    T.eq(rows, FF_SK_heroes, "every hero is sent")
    FF_SK_kinds = 1
end)
T.check("when the file is full, only the rows of other releases that do not fit are left out", function()
    FF_SF_others = (";H9ZZ=1"):rep(400)
    local text = FF_SF_Text()
    T.ok(#text <= FF_SS_ROOM and #text > FF_SS_ROOM - #";H9ZZ=1", "characters: " .. #text)
    T.eq(text:sub(-7), ";H9ZZ=1", "the last row is whole")
end)
