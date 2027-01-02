-- Custom UI frames, the player's selection, and keys the script presses itself.
--
-- The simulation shows one computer, the local player's: each frame keeps its parent, visibility, value and text as that
-- client shows them (the map sets them under GetLocalPlayer). An event carries the player who did it and the frame
-- (T.clickFrame, T.slide); as in the game, a slider also reports a value the script gives it, and the scroll bar of a long
-- text takes a value only while the text is on the screen: until then the text shows its last line.
local W = ...
local H = W.H

W.frameCounts = {}   -- template or name -> how many frames the map made of it
W.frames = {}        -- every frame the map made, in order
W.forcedKeys = {}    -- the keys the script pressed itself (ForceUIKey) on the local player's computer, oldest first

local function newFrame(parent, name, kind, template)
    if name then W.frameCounts[name] = (W.frameCounts[name] or 0) + 1 end
    local f = H("framehandle", { parent = parent, name = name, kind = kind, template = template, visible = true, text = "",
        enabled = true, value = 0.0, alpha = 255, width = 0.0, height = 0.0, scale = 1.0 })
    W.frames[#W.frames + 1] = f
    return f
end
function BlzCreateSimpleFrame(name, owner, createContext)
    local f = newFrame(owner, name)
    f.simple = true
    return f
end
function BlzCreateFrameByType(typeName, name, owner, inherits, createContext) return newFrame(owner, name, typeName, inherits) end
function BlzFrameClearAllPoints(f) if f then f.at = nil end end
function BlzFrameSetAbsPoint(f, point, x, y) if f then f.at = { point = point, x = x, y = y } end end
function BlzFrameSetPoint(f, point, other, otherPoint, x, y)
    if f then f.at = { point = point, other = other, otherPoint = otherPoint, x = x, y = y } end
end
function BlzFrameSetSize(f, width, height) if f then f.width, f.height = width, height end end
function BlzFrameGetWidth(f) return f and f.width or 0.0 end
function BlzFrameGetHeight(f) return f and f.height or 0.0 end
function BlzFrameSetScale(f, scale) if f then f.scale = scale end end
function BlzFrameSetTextAlignment(f, vertical, horizontal) if f then f.align = horizontal end end

-- The game's own frames: one object for each, however often the map asks.
local own = {}
-- a template with a long text -> the name of its scroll bar (FFSettings.fdf)
local SCROLL_BARS = { FFTextBox = "FFTextBoxBar" }
local function named(name, context) return (context or 0) == 0 and name or name .. ":" .. context end
function BlzCreateFrame(name, owner, priority, createContext)
    local f = newFrame(owner, name)
    if SCROLL_BARS[name] then
        own[named(SCROLL_BARS[name], createContext)] = H("framehandle", { parent = f, name = SCROLL_BARS[name], visible = true, text = "", enabled = true, value = 0.0, scrolls = true })
    end
    return f
end
local function ownFrame(key)
    own[key] = own[key] or H("framehandle", { name = key, visible = true, text = "", enabled = true, value = 0.0 })
    return own[key]
end
function BlzGetOriginFrame(kind, index) return ownFrame("origin:" .. GetHandleId(kind) .. ":" .. index) end
function BlzGetFrameByName(name, context) return ownFrame(named(name, context)) end

--- Fires a frame's event for player `slot`.
function W.fireFrame(slot, frame, event, value)
    W.fire("FRAME_EVENT", { player = W.P(slot - 1), frame = frame, frameEvent = event, frameValue = value },
        function(r) return r.frame == frame and r.frameEvent == event end)
end

-- A slider keeps within its range, a scroll bar goes as far as it can.
function BlzFrameSetValue(f, v)
    if f and f.low then v = math.max(f.low, math.min(f.high, v)) end
    if not f or f.value == v or (f.scrolls and not T.frameVisible(f)) then return end
    f.value = v
    W.schedule(W.now, function() W.fireFrame((W.localPlayer or 0) + 1, f, FRAMEEVENT_SLIDER_VALUE_CHANGED, v) end)
end
function BlzFrameGetValue(f) return f and f.value or 0.0 end
function BlzFrameSetVisible(f, flag) if f then f.visible = flag end end
function BlzFrameIsVisible(f) return f ~= nil and f.visible end
function BlzFrameSetText(f, text) if f then f.text = text end end
function BlzFrameAddText(f, text) if f then f.text = f.text == "" and text or f.text .. "\n" .. text end end
function BlzFrameGetText(f) return f and f.text or "" end
function BlzFrameSetTexture(f, texture, flag, blend) if f then f.texture = texture end end
function BlzFrameSetAlpha(f, alpha) if f then f.alpha = alpha end end
function BlzFrameSetTooltip(f, tip) if f and tip then f.tip = tip; f.tooltip = tip; tip.visible = false end end
function BlzFrameSetMinMaxValue(f, low, high) if f then f.low, f.high = low, high end end
function BlzGetAbilityIcon(id) return "icon of " .. W.id2s(id) end
function BlzFrameSetEnable(f, flag)
    if not f then return end
    f.enabled = flag
    if not flag and W.keyboard == f then W.keyboard = nil end
end
function BlzFrameGetEnable(f) return f ~= nil and f.enabled end
function ForceUIKey(key) W.forcedKeys[#W.forcedKeys + 1] = key end

function BlzTriggerRegisterFrameEvent(t, f, ev) return W.addReg({ name = "FRAME_EVENT" }, { trig = t, frame = f, frameEvent = ev }) end
function BlzGetTriggerFrame() return W.ctx().frame end
function BlzGetTriggerFrameEvent() return W.ctx().frameEvent end
function BlzGetTriggerFrameValue() return W.ctx().frameValue or 0.0 end

-- The selection: what the local player's client has selected.
W.selected = {}
function ClearSelection() W.selected = {} end
function SelectUnit(u, flag) if u then W.selected[u] = flag or nil end end
function IsUnitSelected(u, p) return u ~= nil and p == GetLocalPlayer() and W.selected[u] == true end
