-- -vk and -votekick are disabled in games hosted by the EFL bots.
local lobby = T.defaultLobby()
lobby[13] = { name = "CoralShark#113567", observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(20)

T.chat(1, "-vk")
T.advance(1)
T.check("-vk is refused in a bot-hosted game", function()
    T.ok(not udg_Votekick_Is_Active, "udg_Votekick_Is_Active stays false")
    T.eq(#T.buttons(1), 0, "no votekick dialog shown")
    T.eq(T.saw(1, "Votekick is disabled in games hosted by the EFL bots."), 1, "player is told why")
end)

T.chat(1, "-votekick")
T.advance(1)
T.check("-votekick is refused in a bot-hosted game", function()
    T.ok(not udg_Votekick_Is_Active, "udg_Votekick_Is_Active stays false")
    T.eq(#T.buttons(1), 0, "no votekick dialog shown")
    T.eq(T.saw(1, "Votekick is disabled in games hosted by the EFL bots."), 2, "player is told why")
end)
