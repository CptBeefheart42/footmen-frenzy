-- A hero rides an ally's zeppelin only while that ally shares control: without it the hero's player could not get out
-- again. The zeppelin of slot 1 carries the hero of slot 2, its teammate.
local ZEPPELIN = "n00A"
local LET_OUT_S = 1.0

T.lobby()
T.boot()
T.advance(3)
T.pickHeroes()
T.advance(20)   -- past the game's start, which shares control between all teammates
local hero, own = udg_herO[2], udg_herO[1]
local zeppelin = T.unit(1, ZEPPELIN, 0, 0)

--- Puts `u` next to the zeppelin over open ground and lets it board.
local function board(u)
    SetUnitPosition(zeppelin, 0, 0)
    SetUnitPosition(u, 100, 0)
    T.board(u, zeppelin)
end

T.check("allies ride while control is shared", function()
    T.shareUnits(1, 2, true)
    board(hero)
    T.advance(5)
    T.ok(IsUnitInTransport(hero, zeppelin), "the hero stays aboard")
end)

T.check("unticking Share Units lets the hero out below the zeppelin", function()
    SetUnitPosition(zeppelin, 700, 300)
    T.shareUnits(1, 2, false)
    T.advance(LET_OUT_S)
    T.ok(not IsUnitLoaded(hero), "the hero is out")
    T.eq(GetUnitX(hero), 700, "x")
    T.eq(GetUnitY(hero), 300, "y")
end)

T.check("where nobody can stand, the hero gets out where they boarded", function()
    T.shareUnits(1, 2, true)
    board(hero)
    T.cliff(1500, -900)
    SetUnitPosition(zeppelin, 1500, -900)
    T.shareUnits(1, 2, false)
    T.advance(LET_OUT_S)
    T.ok(not IsUnitLoaded(hero), "the hero is out")
    T.eq(GetUnitX(hero), 100, "x")
    T.eq(GetUnitY(hero), 0, "y")
end)

T.check("the zeppelin's owner rides their own zeppelin", function()
    board(own)
    T.advance(5)
    T.ok(IsUnitInTransport(own, zeppelin), "the owner's hero stays aboard")
end)
