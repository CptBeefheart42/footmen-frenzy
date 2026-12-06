-- A hosting bot in a playing slot (not observing) makes the game bot-hosted too: no game-type menu (Solo starts Pub
-- immediately; 799X runs the 10 s Pooling vote then starts Pub).
local lobby = T.defaultLobby()
if T.map == "799x" then
    lobby[3] = { name = "(EFL)CoralShark#113567" }      -- a leading clan tag still matches
else
    lobby[12] = { name = "LustyPuppy#1929" }
end
T.lobby(lobby)
T.boot()
T.advance(2)

if T.map == "799x" then
    T.check("a hosting bot in a player slot: Pooling vote instead of game-type menu", function()
        local btns = T.buttons(1)
        T.eq(#btns, 2, "pooling vote buttons")
        T.eq(btns[1], "Allow Pooling (Default)", "default pooling button")
    end)
    T.advance(11)
else
    T.check("a hosting bot in a player slot: no dialog", function()
        T.eq(#T.buttons(1), 0, "buttons shown to the host")
    end)
end

T.check("a hosting bot in a player slot: Pub mode picked automatically", function()
    T.ok(udg_Host_Picked_A_Game_Mode and udg_mode_pub, "Pub mode picked")
    T.ok(not udg_mode_set_by_host, "not set by a host click")
end)
