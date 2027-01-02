-- The Leaver Gold bar (projects/799x/addons/49-leavergold.j) with two leavers on one team: one bar, and Split moves
-- both leavers' gold to the one player left. Played from another team, whose player never sees the bar.
local M = require("modes")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 4)
T.boot()
T.advance(2)
M.startPro()
T.advance(10)
T.pickHeroes()
M.untilPoolOpen()

T.leave(2)
T.leave(3)
T.gold(1, 0); T.gold(2, 700); T.gold(3, 500)
T.advance(2)
T.check("one bar for the team, never for another team's player", function()
    T.ok(FF_LG_show[1], "team 1 has the bar")
    T.ok(FF_LG_bar ~= nil, "the bar exists on every game")
    T.ok(not T.frameVisible(FF_LG_bar), "slot 4 (team 2) does not see it")
end)

T.clickFrame(4, FF_LG_splitBtn, true)
T.advance(1)
T.check("another team's click moves nothing", function()
    T.eq(T.gold(1), 0, "slot 1"); T.eq(T.gold(2), 700, "slot 2"); T.eq(T.gold(4) >= 0, true, "slot 4")
end)

T.clickFrame(1, FF_LG_splitBtn)
T.advance(1)
T.check("Split gives both leavers' gold to the last player", function()
    T.eq(T.gold(1), 1200, "slot 1"); T.eq(T.gold(2), 0, "slot 2"); T.eq(T.gold(3), 0, "slot 3")
end)
