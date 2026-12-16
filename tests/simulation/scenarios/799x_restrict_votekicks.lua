local M = require("modes")
M.boot()
M.startPub(true, "SD")
T.advance(1)
T.chat(1, "-vk")
T.check("Public blocks ally votes", function()
    T.ok(not udg_Votekick_Is_Active, "no vote")
    T.ok(T.saw(1, "Votekick is disabled in Public") > 0, "explains rejection")
    T.ok(not udg_Votekick_Player_Disabled[1], "no cooldown")
end)
-- Isolate the host guard from the Public guard, then test an allowed lobby.
udg_mode_pub = false
FFR4Pro = true
FF_hostBotGame = true
T.chat(1, "-votekick")
T.check("EFL host blocks votes outside Public too", function()
    T.ok(not udg_Votekick_Is_Active, "no vote")
    T.ok(T.saw(1, "Votekick is disabled in games hosted") > 0, "host guard")
end)
FF_hostBotGame = false
T.chat(1, "-vk")
T.check("an ordinary private lobby can still vote", function()
    T.ok(udg_Votekick_Is_Active, "vote started")
end)
