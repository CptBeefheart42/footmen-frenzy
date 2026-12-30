-- A pooling teammate who can no longer take gold (left the game, or their base fell) gets nothing more: the sender is told
-- once, keeps the gold, and is asked again with the teammates who are left. With nobody left there is no question.
local M = require("modes")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(2)
M.startPro()
T.advance(10)
T.pickHeroes()
M.untilPoolOpen()

local function offers(slot, text)
    for _, b in ipairs(T.buttons(slot)) do
        if tostring(b):find(text, 1, true) then return true end
    end
    return false
end

M.openPool(1)
T.click(1, "Bravo")
T.gold(1, 0); T.gold(2, 0)
T.advance(3)
T.flush()
local before = { [1] = T.stats(1), [2] = T.stats(2) }

T.leave(2)
T.advance(1)
T.gold(1, 800)
T.advance(5)
T.flush()
T.check("the autopool stops when the teammate leaves, and says so once", function()
    T.eq(udg_autopoolto[1], 0, "no teammate chosen")
    T.eq(T.gold(1), 800, "slot 1 keeps its gold")
    T.eq(T.gold(2), 0, "the leaver gets nothing")
    T.eq(T.saw(1, "Bravo#2222|r can no longer take gold"), 1, "slot 1 is told once")
    T.eq(T.stats(1).pool_out, before[1].pool_out, "pool_out(1) unchanged")
    T.eq(T.stats(1).inh_out, before[1].inh_out, "inh_out(1) unchanged")
    T.eq(T.stats(2).inh_in, before[2].inh_in, "inh_in(2) unchanged")
end)

T.key(1, OSKEY_F3)
T.advance(0)
T.check("F3 asks again and offers only who is left", function()
    T.ok(offers(1, "Charlie"), "slot 3 offered")
    T.ok(not offers(1, "Bravo"), "the leaver is not offered")
    T.eq(T.gold(1), 800, "nothing sent")
end)
T.click(1, "Charlie")
T.advance(0)

T.kill(T.unitsOf(3, "hbar")[1], T.unit(4, T.footman()))
T.advance(5)
T.check("an F3 teammate whose base fell is dropped too", function()
    T.ok(not udg_player_active[3], "slot 3 is out")
    T.eq(udg_autopoolto[1], 0, "no teammate chosen")
    T.eq(T.saw(1, "Charlie#3333|r can no longer take gold"), 1, "slot 1 is told once")
end)

T.key(1, OSKEY_F3)
T.advance(0)
T.chat(1, "-pool")
T.advance(0)
T.check("nobody left: F3 and -pool say so, without a question", function()
    T.eq(#T.buttons(1), 0, "no question")
    T.eq(T.saw(1, "no teammate left to send gold to"), 2, "told for F3 and for -pool")
end)
