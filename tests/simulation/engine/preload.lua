-- Preload files: the way a map writes files to disk (CustomMapData) and reads them back.
--
-- A map writes a file by collecting strings (Preload) and saving them (PreloadGenEnd). The real
-- client keeps at most 259 characters of each string and silently drops the rest; a longer string
-- is a script error here, stored cut like the game does.
--
-- The client ignores a file whose name has no ending (`.txt`, `.pld`) and says nothing: it writes none and reads none.
--
-- A map reads a file by running it as a script (Preloader). The map's FileIO code writes strings that close the
-- Preload call and add `call BlzSetAbilityTooltip(<ability>, "<text>", <level>)`: running the file puts the text into
-- tooltips, where the map finds it. Running a file here does exactly that, and nothing else of its script.
local W = ...

local PRELOAD_MAX = 259

W.files = {}          -- file name -> its strings, as of the latest write
W.readsFail = false   -- the client can't read files (T.filesUnreadable)
local buffer = nil
local tooltips = {}   -- ability id -> level -> text

function PreloadGenClear() buffer = {} end
function PreloadGenStart() buffer = buffer or {} end
function Preload(s)
    if #s > PRELOAD_MAX then
        W.report("Preload string of " .. #s .. " chars (the game cuts it at " .. PRELOAD_MAX .. "): " .. s:sub(1, 60) .. "...", "Preload")
        s = s:sub(1, PRELOAD_MAX)
    end
    if buffer then buffer[#buffer + 1] = s end
end
function PreloadGenEnd(name)
    if name:match("%.%w+$") then
        W.files[name] = buffer or {}
        W.fileWrites[name] = (W.fileWrites[name] or 0) + 1
    end
    buffer = nil
end
W.fileWrites = {}     -- file name -> how often the map wrote it

function BlzGetAbilityTooltip(id, level)
    return (tooltips[id] or {})[level] or ("Tool tip missing! " .. tostring(id))
end
function BlzSetAbilityTooltip(id, text, level)
    tooltips[id] = tooltips[id] or {}
    tooltips[id][level] = text
end

--- The tooltip calls in a file's text, in order: { { id, text, level }, ... }.
function W.tooltipCalls(text)
    local out = {}
    for id, value, level in text:gmatch('call BlzSetAbilityTooltip%((%d+), "([^"\n]*)", (%d+)%)') do
        out[#out + 1] = { tonumber(id), value, tonumber(level) }
    end
    return out
end

-- The client keeps the text of a file it has read: every later reading gives that text, whatever was saved since.
W.firstRead = {}
function Preloader(name)
    if W.readsFail or not (W.firstRead[name] or W.files[name]) then return end
    W.firstRead[name] = W.firstRead[name] or table.concat(W.files[name], "\n")
    for _, call in ipairs(W.tooltipCalls(W.firstRead[name])) do
        BlzSetAbilityTooltip(call[1], call[2], call[3])
    end
end
function PreloadStart() end
function PreloadEnd() end
function PreloadRefresh() end
