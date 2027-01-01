-- The camera zoom a player chooses is saved on their own computer: <zoom>|<hero keys>. The game only takes file names
-- with an ending, and so does the simulation (engine/preload.lua). The start of the match sets every player's camera
-- back to the game's own; the player's zoom comes after it.
local M = require("modes")
M.boot()

T.check("the chosen zoom is saved in ff-config.txt", function()
    T.chat(1, "-zoom 2500")
    T.advance(3)
    local text = table.concat(T.file("ff-config.txt") or {})
    T.ok(text:find('"-2500|', 1, true), "the file holds the zoom: " .. text)
end)

T.check("the match starts with the player's zoom", function()
    M.startPub(false, "AP")
    T.advance(3)
    T.eq(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE), 2500, "the camera's distance")
end)
