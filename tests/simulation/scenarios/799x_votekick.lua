-- Outside bot-hosted games (even when a watcher bot like MangoThief is observing), -vk still works.
local lobby = T.defaultLobby()
lobby[13] = { name = "MangoThief#115445", observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(2)
T.click(1, T.buttons(1)[1]) -- host picks Public
T.advance(20)

T.chat(1, "-vk")
T.advance(1)
T.check("-vk opens the votekick dialog in non-bot-hosted games", function()
    T.ok(udg_Votekick_Is_Active, "udg_Votekick_Is_Active")
    T.ok(#T.buttons(1) >= 2, "votekick dialog has ally + cancel buttons")
    T.eq(T.saw(1, "Votekick is disabled"), 0, "no refusal")
end)
