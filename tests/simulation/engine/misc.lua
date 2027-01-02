-- Engine calls with no behaviour to model (UI, effects, game settings, caches, sounds) that must
-- still hand back an object or a sensible value, because the map uses the result at init.
local W = ...
local H = W.H

function CreateMultiboard() return H("multiboard") end
function MultiboardGetItem() return H("multiboarditem") end
function CreateLeaderboard() return H("leaderboard") end
function CreateQuest() return H("quest") end
W.textClears = 0    -- how often the local player's on-screen texts were cleared
function ClearTextMessages() W.textClears = W.textClears + 1 end
function QuestCreateItem() return H("questitem") end
-- Fog modifiers over a rect, kept so a scenario can ask what a player sees (T.sees); radius ones see nothing.
W.fogs = {}
function CreateFogModifierRect(p, state, r)
    local f = H("fogmodifier", { player = p, state = state, rect = r, on = false })
    table.insert(W.fogs, f)
    return f
end
function FogModifierStart(f) if f then f.on = true end end
function FogModifierStop(f) if f then f.on = false end end
function DestroyFogModifier(f) if f then f.on = false end end
function CreateFogModifierRadius() return H("fogmodifier") end
function CreateTextTag() return H("texttag") end
function AddSpecialEffect() return H("effect") end
-- Effects on units, kept until they are destroyed, so a scenario can ask what a unit wears (T.worn).
W.worn = {}
function AddSpecialEffectTarget(path, u, point)
    local e = H("effect", { path = path, unit = u, point = point, scale = 1.0 })
    W.worn[e] = true
    return e
end
function DestroyEffect(e) if e then W.worn[e] = nil end end
function BlzSetSpecialEffectScale(e, scale) if e then e.scale = scale end end
function GetGameSpeed() return MAP_SPEED_FASTEST end
function GetGameDifficulty() return MAP_DIFFICULTY_NORMAL end
function GetResourceDensity() return MAP_DENSITY_MEDIUM end
function GetCreatureDensity() return MAP_DENSITY_MEDIUM end
function GetGameTypeSelected() return GAME_TYPE_USE_MAP_SETTINGS end
function IsGameTypeSupported() return true end
function GetFloatGameState(s) if s == GAME_STATE_TIME_OF_DAY then return 12.0 end return 0.0 end
function GetIntegerGameState() return 0 end
function ReloadGameCachesFromDisk() return false end
function InitGameCache() return H("gamecache") end
-- the local player's minimap picture (nil: the map's own)
function BlzChangeMinimapTerrainTex(file) W.minimapPicture = file return true end
function GetSoundDuration() return 0 end
function GetSoundFileDuration() return 0 end

-- Camera fields: track values written by SetCameraField (default target distance = 1650 as in WC3).
W.cameraFields = {}
function SetCameraField(which, value, duration)
    if which ~= nil then W.cameraFields[which] = value end
end
function GetCameraField(which)
    if which ~= nil and W.cameraFields[which] ~= nil then return W.cameraFields[which] end
    if which == CAMERA_FIELD_TARGET_DISTANCE then return 1650.0 end
    return 0.0
end
-- the game's own camera: every field back at its default
function ResetToGameCamera() W.cameraFields = {} end

-- On-screen text, kept per receiving player in order (T.texts). Blizzard.j's force variants call these only for the
-- local player, as the game shows them only there.
W.texts = {}
local function say(p, msg)
    local id = GetPlayerId(p)
    W.texts[id] = W.texts[id] or {}
    table.insert(W.texts[id], msg)
end
function DisplayTextToPlayer(p, x, y, msg) say(p, msg) end
function DisplayTimedTextToPlayer(p, x, y, duration, msg) say(p, msg) end
