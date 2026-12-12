-- F3 on 799X: the gold above the reserve goes to the pooling teammate at once.
--   - with nobody chosen, F3 opens the pooling question ("Who do you want to send gold to?") with the teammates and
--     Cancel; Cancel changes nothing;
--   - a teammate chosen there becomes F3's teammate and nothing is sent yet; the autopool stays off, and the next F3
--     sends the gold without asking again;
--   - choosing a teammate with -pool switches the autopool on; turning it off keeps the teammate for F3.
local M = require("modes")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(2)
M.startPro()
T.advance(10)
T.pickHeroes()
M.untilPoolOpen()

local bravo = GetPlayerName(T.player(2))
local function has(list, text)
    for _, b in ipairs(list) do
        if tostring(b):find(text, 1, true) then return true end
    end
    return false
end

T.gold(1, 1000); T.gold(2, 0)
T.key(1, OSKEY_F3)
T.advance(0)
T.check("F3 with nobody chosen opens the pooling question", function()
    local buttons = T.buttons(1)
    T.ok(has(buttons, bravo), "slot 2 offered")
    T.ok(has(buttons, "Cancel"), "Cancel offered")
    T.ok(not has(buttons, "AutoPool off"), "no autopool switch from F3")
    T.eq(T.gold(1), 1000, "nothing sent yet")
end)

T.click(1, "Cancel")
T.advance(0)
T.check("Cancel changes nothing", function()
    T.eq(udg_autopoolto[1], 0, "no teammate chosen")
    T.eq(T.gold(1), 1000, "gold stays")
end)

T.key(1, OSKEY_F3)
T.advance(0)
T.click(1, bravo)
T.advance(0)
T.check("choosing through F3 only selects the teammate", function()
    T.eq(udg_autopoolto[1], 2, "F3's teammate is slot 2")
    T.eq(T.gold(1), 1000, "nothing sent yet")
    T.eq(T.saw(1, "to send your gold to"), 1, "slot 1 is told to press F3")
end)

T.advance(3)
T.check("the autopool stays off for an F3 teammate", function()
    T.eq(T.gold(1), 1000, "slot 1 keeps its gold")
    T.eq(T.gold(2), 0, "slot 2 got nothing")
end)

T.key(1, OSKEY_F3)
T.advance(0)
T.check("the next F3 sends without asking", function()
    T.eq(#T.buttons(1), 0, "no question")
    T.eq(T.gold(1), 0, "slot 1 sent it")
    T.eq(T.gold(2), 1000, "slot 2 got it")
end)

T.check("-pool still switches the autopool on", function()
    local left, moved = M.autopool(1, 2, 400)
    T.eq(left, 0, "gold left with slot 1")
    T.eq(moved, 400, "the autopool moved it")
end)

-- "Turn AutoPool off" in -pool's question
M.openPool(1)
M.closePool(1)
T.gold(1, 300)
local before = T.gold(2)
T.advance(3)
T.check("turning the autopool off keeps the teammate for F3", function()
    T.eq(udg_autopoolto[1], 2, "slot 2 still chosen")
    T.eq(T.gold(1), 300, "no autopool")
    T.ok(T.saw(1, "still sends your gold to") >= 1, "slot 1 is told")
    T.key(1, OSKEY_F3)
    T.advance(0)
    T.eq(T.gold(1), 0, "F3 sent it")
    T.eq(T.gold(2) - before, 300, "slot 2 got it")
end)
