-- An observer's minimap picture covers the same part of the map as the building dots on it. The game places the dots
-- by the watcher's camera limits plus a fixed margin on every side and spreads the picture over the same area, so an
-- observer, whose camera reaches further than a player's, needs a picture of that larger area.
local MARGIN = 512
-- the picture and the part of the map it shows (drawn by tools/observer_minimap.py, tests/test_observer_minimap.py)
local PICTURE = "war3mapImported\\ObserverMinimap.blp"
local SHOWN = { minx = -3840, miny = -4096, maxx = 3840, maxy = 3584 }

local lobby = T.defaultLobby()
lobby[13] = { name = "Oscar#1313", observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(5)

T.check("an observer's minimap picture fits the building dots", function()
    T.eq(GetPlayerTeam(T.player(13)), 4, "observer team")
    T.eq(T.minimapPicture(), PICTURE, "the observer's picture")
    local limits = T.cameraBounds()
    T.eq(limits.minx - MARGIN, SHOWN.minx, "left")
    T.eq(limits.miny - MARGIN, SHOWN.miny, "bottom")
    T.eq(limits.maxx + MARGIN, SHOWN.maxx, "right")
    T.eq(limits.maxy + MARGIN, SHOWN.maxy, "top")
end)
