-- Players keep the map's own minimap picture, which fits their camera limits.
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(5)
T.check("a player keeps the map's own minimap picture", function()
    T.eq(T.minimapPicture(), nil, "minimap picture")
end)
