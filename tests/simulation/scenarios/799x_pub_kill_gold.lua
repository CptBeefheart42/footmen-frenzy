-- Public kill gold & XP: RC6 native engine bounty and XP are used (no 799X P67/P80 Pub catch-up handler).
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

T.check("Public games use native RC6 bounty and XP without P67/P80", function()
    T.eq(P80_Running, nil, "no P80 custom gold/XP handler")
    T.eq(P67_Enabled, nil, "no P67 Pub XP catch-up")
end)
