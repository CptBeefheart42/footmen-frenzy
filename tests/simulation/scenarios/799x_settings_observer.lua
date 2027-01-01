-- A bot-hosted game in which every player saved a pooling vote, watched by an observer who saved the automatic camera:
-- no question appears, the game starts at once, and the observer's camera runs by itself.
local M = require("modes")
T.putFile("ff-settings.txt", "FFS1;camera.observer=auto;pool.keep=150;pool.menu=on;vote.pool=none")
local lobby = T.defaultLobby()
lobby[13] = { name = "CoralShark#113567", observer = true }
lobby[14] = { name = "Oscar#1414", observer = true }
T.lobby(lobby, 14)
T.boot()
for _, slot in ipairs({ 1, 2, 4 }) do T.sync(slot, "ffset", "vote.pool=none") end
T.sync(1, "ffset", "camera.observer=auto")
T.advance(2)
T.check("everybody saved a vote: the game starts without a question", function()
    T.eq(M.starts(), 1, "started")
    for _, slot in ipairs({ 1, 2, 4 }) do T.eq(#T.buttons(slot), 0, "slot " .. slot) end
end)
M.checkNoPool()
T.check("the automatic camera runs for the observer who chose it, and for no player", function()
    T.eq(FF_oc_mode[13], 2, "slot 14: automatic")
    T.eq(FF_oc_mode[12], 0, "slot 13 chose nothing")
    T.eq(FF_oc_mode[0], 0, "slot 1 plays")
end)
FF_SH_Set(FF_SO_CAMERA_OBSERVER, "manual"); T.advance(1)
T.check("\"I move it\" stops it at once, and the camera keeps the player's zoom", function()
    T.eq(FF_oc_mode[13], 0, "slot 14"); T.eq(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE), zoom_Get(), "distance")
end)
FF_SH_Set(FF_SO_CAMERA_OBSERVER, "auto"); T.advance(1)
T.check("and it can be switched on again", function() T.eq(FF_oc_mode[13], 2, "slot 14") end)
T.check("an observer's pooling choices do nothing", function() T.eq(#T.buttons(14), 0, "slot 14") end)
