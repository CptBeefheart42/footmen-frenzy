-- A lobby hosted by one of our bots (the bot watches from observer slot 13): the human host never gets the
-- game-type dialog. On Solo the map starts Pub immediately; on 799X it opens the fast-track Pooling vote (10 s,
-- tie/timeout = Pooling ON) and starts Pub SD with endless colossals.
local lobby = T.defaultLobby()
local bot = T.map == "799x" and "CoralShark#113567" or "OhNaahs#1537"
lobby[13] = { name = bot, observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(2)

if T.map == "799x" then
    T.check("bot-hosted 799X skips the game-type menu and shows the Pooling vote to active humans", function()
        for _, slot in ipairs({ 1, 2, 4 }) do
            local btns = T.buttons(slot)
            T.eq(#btns, 2, "pooling vote buttons for slot " .. slot)
            T.eq(btns[1], "Allow Pooling (Default)", "default button for slot " .. slot)
            T.eq(btns[2], "No Pool", "no-pool button for slot " .. slot)
        end
    end)
    T.advance(11)
else
    T.check("no game-type dialog for the host in a bot-hosted game", function()
        T.eq(#T.buttons(1), 0, "buttons shown to the host")
    end)
end

T.check("the map picked Pub mode by itself", function()
    T.ok(udg_Host_Picked_A_Game_Mode, "udg_Host_Picked_A_Game_Mode")
    T.ok(udg_mode_pub, "udg_mode_pub")
    T.ok(not udg_mode_set_by_host, "not set by a host click")
    T.eq(udg_selected_mode, 3, "udg_selected_mode (SD)")
    if T.map == "799x" then
        T.ok(not FFR4NoPool, "bot-hosted Pub defaults to Pooling ON on timeout/tie")
        T.ok(not PBI_Active(), "PBI is inactive when Pooling is ON")
        T.eq(udg_colossal_max_wave, 0, "endless colossals in bot-hosted Pub")
    end
end)

local starts = GetTriggerExecCount(gg_trg_Start_game)
T.advance(10)
T.flush()
T.check("the game starts once, and the AFK default does not start it again", function()
    T.ok(starts >= 1, "Start_game ran")
    T.eq(GetTriggerExecCount(gg_trg_Start_game), starts, "Start_game runs after the AFK timer")
end)
T.check("ff_result reports the Pub game", function()
    local m = T.rows(T.dataFile("ff_result"), "modes")[1]
    T.ok(m, "modes row")
    T.eq(m.kv.pub, 1, "pub")
    T.eq(m.kv.sel, 3, "sel")
end)
