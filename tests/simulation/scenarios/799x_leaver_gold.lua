-- The Leaver Gold bar (projects/799x/addons/49-leavergold.j) with one leaver: shown to the leaver's team only while
-- the leaver's base stands, from the moment pooling opens. Split moves the leaver's gold at once, Auto every second
-- while it is on; the gold counts as inherited, no building changes owner, and the result file counts who used which
-- way (cmd counters).
local M = require("modes")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(2)
M.startPro()
T.advance(10)
T.pickHeroes()
T.advance(5)

T.check("no bar without a leaver", function()
    T.ok(FF_LG_bar == nil or not T.frameVisible(FF_LG_bar), "bar hidden")
end)

local function buildings(slot)
    local n = 0
    for _, u in ipairs(T.unitsOf(slot)) do
        if IsUnitType(u, UNIT_TYPE_STRUCTURE) then n = n + 1 end
    end
    return n
end
local built = buildings(2)
T.leave(2)
T.advance(2)
T.check("no bar before pooling opens", function()
    T.ok(not FFR4_PoolingAllowed(), "pooling still locked")
    T.ok(not FF_LG_show[1], "team 1 has no bar yet")
end)

M.untilPoolOpen()
T.gold(1, 0); T.gold(2, 1000); T.gold(3, 0)
T.advance(2)
T.check("the leaver's team sees the bar, with Auto off", function()
    T.ok(FF_LG_show[1], "team 1 has the bar")
    T.ok(not FF_LG_show[2], "team 2 has none")
    T.ok(T.frameVisible(FF_LG_bar), "the local player (team 1) sees it")
    T.ok(BlzFrameGetText(FF_LG_autoText):find("Auto", 1, true) and BlzFrameGetText(FF_LG_autoText):find("909090", 1, true), "Auto gray")
    T.eq(T.gold(2), 1000, "nothing moves by itself")
    T.eq(T.saw(1, "gold coin|r bar"), 1, "told once about the bar")
end)

T.clickFrame(1, FF_LG_splitBtn)
T.advance(1)
T.check("Split moves the leaver's gold to both allies", function()
    T.eq(T.gold(1), 500, "slot 1"); T.eq(T.gold(3), 500, "slot 3"); T.eq(T.gold(2), 0, "leaver")
end)

T.gold(2, 301)
T.clickFrame(3, FF_LG_autoBtn)
T.advance(1)
T.check("Auto on: green, and the gold follows", function()
    T.ok(FF_LG_auto[1], "Auto on for team 1")
    T.ok(BlzFrameGetText(FF_LG_autoText):find("00ff00", 1, true), "Auto green")
    T.eq(T.gold(2), 1, "what does not divide stays")
    T.eq(T.gold(1), 650, "slot 1"); T.eq(T.gold(3), 650, "slot 3")
end)
local before = T.gold(1)
T.gold(2, 200)
T.advance(2)
T.check("Auto keeps moving new gold", function()
    T.ok(T.gold(2) < 2, "the leaver keeps at most what does not divide")
    T.ok(T.gold(1) - before >= 100, "slot 1 gets its share")
end)
T.clickFrame(1, FF_LG_autoBtn)
T.gold(2, 400)
T.advance(2)
T.check("Auto off: gray, the gold stays", function()
    T.ok(not FF_LG_auto[1], "Auto off")
    T.ok(BlzFrameGetText(FF_LG_autoText):find("909090", 1, true), "Auto gray")
    T.eq(T.gold(2), 400, "leaver keeps it")
end)

T.check("no building changes owner", function()
    T.ok(built > 0, "the leaver has buildings")
    T.eq(buildings(2), built, "the leaver's buildings stay the leaver's")
    T.ok(GetOwningPlayer(udg_base[2]) == Player(1), "the base stays the leaver's")
end)

local destroyer = T.unitsOf(1, "h02Q")[1]
T.cast(destroyer, "A06W")
T.advance(2)
T.flush()
T.check("destroying the base still splits the gold and hides the bar", function()
    T.eq(T.gold(2), 0, "leaver's gold paid out")
    T.ok(not FF_LG_show[1], "no bar for team 1")
    T.ok(not T.frameVisible(FF_LG_bar), "bar hidden")
end)
T.check("inherited gold and usage counters in the result file", function()
    T.ok(T.stats(2).inh_out >= 1000 + 300 + 200 + 400, "inh_out(2): Split, Auto and the destroyed base")
    T.eq(T.stats(1).inh_in + T.stats(3).inh_in, T.stats(2).inh_out, "inh_in(1) + inh_in(3) = inh_out(2)")
    T.eq(T.use(1, "cmd").lgsplit, 1, "lgsplit(1)")
    T.eq(T.use(3, "cmd").lgauto, 1, "lgauto(3)")
    T.eq(T.use(1, "cmd").lgauto, nil, "switching Auto off is not counted")
    T.eq(T.use(1, "cmd").lgdestroy, 1, "lgdestroy(1)")
end)
