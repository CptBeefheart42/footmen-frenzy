-- Every option with every value it can have, saved and read again; and files that are missing, empty or cut off anywhere.
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(3)

-- the options a player can choose: those that are keys only while own keys are on
local CHOICES = {}
for option = 1, FF_SO_count do
    if FF_CFG_MENU_PAGES_HOTKEYS or FF_SO_values[option] ~= FF_SO_ANY_KEY then CHOICES[#CHOICES + 1] = option end
end
local function forget() for i = 1, FF_SO_count do FF_SO_mine[i] = FF_SO_standard[i] end end
local function load() T.restartClient(); forget(); FF_SS_Load(); FF_SS_LoadKeys() end
local function keys()
    local out = { "none", "F2", "F3", "F4" }
    for i = 1, 26 do out[#out + 1] = FF_KN_LETTERS:sub(i, i); out[#out + 1] = "Alt-" .. FF_KN_LETTERS:sub(i, i) end
    for i = 0, 9 do out[#out + 1] = "Num" .. i; out[#out + 1] = "Alt-Num" .. i end
    return out
end
local function range(option)
    local low, high = FF_SO_values[option]:match("^(%d+)%.%.(%d+)$")
    return math.tointeger(tonumber(low or "x")), math.tointeger(tonumber(high or "x"))
end
local function values(option)
    if FF_SO_values[option] == FF_SO_ANY_KEY then return keys() end
    local low, high = range(option)
    if low then return { tostring(low), tostring((low + high) // 2), tostring(high) } end
    local out = {}
    for value in FF_SO_values[option]:gmatch("[^|]+") do out[#out + 1] = value end
    return out
end

T.check("every value of every option comes back from the file", function()
    for _, option in ipairs(CHOICES) do
        for _, value in ipairs(values(option)) do
            T.ok(FF_SO_Valid(option, value), FF_SO_name[option] .. " can be " .. value)
            forget()
            FF_SO_mine[option] = value
            FF_SS_Save()
            load()
            T.eq(FF_SO_mine[option], value, FF_SO_name[option])
        end
    end
end)
T.check("a value that is not in the list is refused", function()
    for option = 1, FF_SO_count do
        local _, high = range(option)
        for _, bad in ipairs({ high and tostring(high + 1) or "51", "7.5" }) do
            T.ok(not FF_SO_Valid(option, bad), FF_SO_name[option] .. " = " .. bad)
        end
    end
    for _, bad in ipairs({ "", "0|50", "|", "-50", "050", "AUTO?", "Alt-F4", "F9", "Num10", "q1", "Esc" }) do
        for option = 1, FF_SO_count do T.ok(not FF_SO_Valid(option, bad), FF_SO_name[option] .. " = " .. bad) end
    end
end)

-- a file with something in every row
forget()
for _, option in ipairs(CHOICES) do local list = values(option); FF_SO_mine[option] = list[#list] end
FF_SS_Save()
local whole = T.saved("ff-settings.txt")
T.check("a file cut off anywhere gives only allowed values", function()
    for length = 0, #whole do
        T.putFile("ff-settings.txt", whole:sub(1, length))
        load()
        for _, option in ipairs(CHOICES) do T.ok(FF_SO_Valid(option, FF_SO_mine[option]), length .. " characters: " .. FF_SO_name[option] .. " = " .. tostring(FF_SO_mine[option])) end
    end
end)
T.check("no file, an empty one and one of another kind give the standard values", function()
    for _, text in ipairs({ false, "", "FFS2;pool.keep=150", "pool.keep=150", "FFS1" }) do
        T.removeFiles()
        if text then T.putFile("ff-settings.txt", text) end
        load()
        for option = 1, FF_SO_count do T.eq(FF_SO_mine[option], FF_SO_standard[option], tostring(text) .. ": " .. FF_SO_name[option]) end
    end
end)
T.check("a file with more rows of other versions than there is room for still saves the player's own", function()
    local rows = {}
    for i = 1, 100 do rows[i] = "future.option" .. i .. "=yes" end
    T.putFile("ff-settings.txt", "FFS1;pool.keep=150;" .. table.concat(rows, ";"))
    load()
    FF_SO_mine[FF_SO_Find("pool.menu")] = "on"
    FF_SS_Save()
    load()
    T.eq(FF_SO_mine[FF_SO_Find("pool.keep")], "150", "pool.keep")
    T.eq(FF_SO_mine[FF_SO_Find("pool.menu")], "on", "pool.menu")
    local text = T.saved("ff-settings.txt")
    T.ok(text:find(";future.option1=yes;", 1, true) and #text > 1900 and #text <= 2000, "and as many of the other rows as fit: " .. #text)
    T.ok(text:match(";future%.option%d+=yes$"), "each of them whole")
end)
