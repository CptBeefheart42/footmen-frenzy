-- Bot-hosted 799X game where a 2-1 majority votes No Pool: skips the game-type menu, shows only the Pooling vote
-- (no Hero Mode vote), fast-tracks immediately once all active humans click, and starts Pub No-Pool SD with PBI
-- active and endless colossals.
local M = require("modes")
local lobby = T.defaultLobby()
lobby[13] = { name = "CoralShark#113567", observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(2)

M.votePool(1, false)
T.check("bot-hosted vote has no Hero Mode step: slot 1 dialog closes after clicking", function()
    T.eq(#T.buttons(1), 0, "no follow-up dialog for slot 1")
    T.eq(M.starts(), 0, "waits for remaining active humans")
end)

M.votePool(2, false)
M.votePool(4, true)
local gold = T.gold(1)

T.check("early-finish: bot-hosted game starts immediately once all active humans vote", function()
    T.eq(M.starts(), 1, "started without waiting for 10 s timer")
    T.ok(udg_mode_pub, "udg_mode_pub")
    T.eq(udg_selected_mode, 3, "udg_selected_mode (SD)")
    T.eq(udg_colossal_max_wave, 0, "endless colossals")
end)
M.checkStart(gold, 100)
M.checkTaverns("SD")
M.checkNoPool()
T.flush()
M.checkModes({ sel = 3, pub = 1, inhouse = 0, pro = 0, colossal = -1 })
