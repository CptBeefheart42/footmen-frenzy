-- A player without any file: the map shows them the game's own zoom in both sliders, and writes nothing until they choose
-- something themselves.
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(5)

T.check("no file is written for a player who chose nothing", function()
    T.eq(zoom_Get(), 1650, "the game's own zoom")
    T.eq(T.writes("ff-config.txt"), 0, "ff-config.txt: " .. tostring(T.saved("ff-config.txt")))
    T.eq(T.writes("ff-settings.txt"), 0, "ff-settings.txt")
end)
T.key(1, OSKEY_F9); T.advance(3); T.key(1, OSKEY_F9); T.advance(3)
T.check("looking at the window is no choice", function() T.eq(T.writes("ff-config.txt") + T.writes("ff-settings.txt"), 0, "writes") end)

zoom_Set(2200); T.advance(3)
T.check("a chosen zoom is saved", function() T.eq(T.saved("ff-config.txt"), "2200|", "ff-config.txt") end)
