-- No-Pool (pooling.pub_open_s=-1): no gold between allies, so the Leaver Gold bar (projects/799x/addons/
-- 49-leavergold.j) never shows and its buttons move nothing; destroying the leaver's base still splits its gold, and
-- the 20-second reminder about it stays.
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(20)
T.pickHeroes()
T.advance(5)

T.leave(2)
T.gold(1, 0); T.gold(2, 1000); T.gold(3, 0)
T.advance(25)
T.check("No-Pool: no bar", function()
    T.ok(FFR4NoPool, "a No-Pool game")
    T.ok(not FF_LG_show[1], "team 1 has no bar")
    T.ok(FF_LG_bar == nil or not T.frameVisible(FF_LG_bar), "bar hidden")
    T.ok(T.saw(1, "Destroy their base to split it.") >= 2, "the reminder repeats")
end)

if FF_LG_bar then
    T.clickFrame(1, FF_LG_splitBtn)
    T.clickFrame(1, FF_LG_autoBtn)
    T.advance(2)
end
T.check("No-Pool: the buttons move nothing", function()
    T.eq(T.gold(2), 1000, "leaver keeps the gold")
    T.ok(not FF_LG_auto[1], "Auto stays off")
end)

T.cast(T.unitsOf(1, "h02Q")[1], "A08D")
T.advance(1)
T.check("No-Pool: Collect Gold (A08D) is blocked", function()
    T.eq(T.gold(2), 1000, "leaver keeps the gold")
    T.eq(T.gold(1), 0, "slot 1 receives nothing")
    T.eq(T.gold(3), 0, "slot 3 receives nothing")
    T.ok(T.saw(1, "Collect Gold:") >= 1, "caster is told pooling is disabled")
end)

T.cast(T.unitsOf(1, "h02Q")[1], "A06W")
T.advance(2)
T.check("No-Pool: destroying the base still splits the gold", function()
    T.eq(T.gold(1) + T.gold(3), 1000, "allies received it")
end)
