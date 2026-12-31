-- Host picker: Teal (slot 3) receives the game-type dialog when present as an active human (Red does not).
local M = require("modes")
M.boot({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
         [4] = { name = "Delta#4444" } })

T.check("Teal (slot 3) is chosen as host and sees the 3-button dialog", function()
    T.eq(M.hostSlot(), 3, "udg_Host is slot 3 (Teal)")
    T.eq(#T.buttons(3), 3, "3 buttons shown to Teal")
    T.eq(#T.buttons(1), 0, "no dialog shown to Red")
end)

M.pick("inhouse")
T.ok(M.pickPrivateColos(5), "Teal picks 5 colossal waves")
T.check("Teal picks Private with 5 colossal waves and starts SD", function()
    T.eq(M.starts(), 1, "game started")
    T.eq(udg_colossal_on, true, "colossals on")
    T.eq(udg_colossal_max_wave, 5, "5 colossal waves")
end)
T.flush()
M.checkModes({ pub = 0, inhouse = 1, sel = 3, colossal = 5 })
