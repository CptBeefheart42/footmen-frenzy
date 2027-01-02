-- Counting which settings are used (projects/799x/addons/51n-settings-usage.j), seen from the bot that watches the game:
-- how many people have a value, did something or opened a page, each person once, and nothing that says who.
local lobby = T.defaultLobby()
lobby[13] = { name = "MangoThief#115445", observer = true }
lobby[14] = { name = "Oscar#1414", observer = true }
T.lobby(lobby, 13)
T.boot()
T.advance(1)

local function thing(name)
    for i = 1, FF_SU_count do if FF_SU_name[i] == name then return tostring(i) end end
    error("nothing called " .. name .. " is counted")
end
local function file() return T.dataFile("ff_menu") end
local function rows(kind)
    local found = {}
    for _, row in ipairs(T.rows(file(), kind)) do found[#found + 1] = table.concat(row.parts, ",", 2) end
    table.sort(found)
    return table.concat(found, " ")
end

T.advance(12)
T.check("without any use the file says how many people could have used the menu", function()
    T.ok(file() and file():match("^ff_menu_%d+%.txt$"), "file name: " .. tostring(file()))
    T.eq(T.file(file())[1], "format,1", "first record")
    T.eq(rows("people"), "3,1", "players, observers; the bot is neither")
    T.eq(rows("option") .. rows("did"), "", "nothing used")
end)

T.sync(1, "ffset", "pool.keep=150"); T.sync(2, "ffset", "pool.keep=500"); T.sync(4, "ffset", "pool.keep=150")
T.sync(2, "ffset", "vote.pool=allow"); T.sync(4, "ffset", "key.summons=Q")
for _, slot in ipairs({ 1, 2, 14 }) do T.sync(slot, "ffuse", thing("page.game")) end
T.sync(1, "ffuse", thing("page.game"))
T.sync(4, "ffuse", thing("key.hero.skill1"))
T.sync(4, "ffuse", thing("use.skill"))
for _, nonsense in ipairs({ "0", "-3", "127", "99999", "page" }) do T.sync(2, "ffuse", nonsense) end
T.advance(12)
T.check("each person counts once for each thing", function()
    T.eq(rows("option"), "pool.keep,150,2 pool.keep,500,1 vote.pool,allow,1", "values that are not the standard")
    T.eq(rows("did"), "key.hero.skill1,1 page.game,3 use.skill,1", "what people did")
end)
T.sync(1, "ffset", "pool.keep=0")
T.advance(12)
T.check("a value counts as it is, not as it was", function()
    T.eq(rows("option"), "pool.keep,150,1 pool.keep,500,1 vote.pool,allow,1", "slot 1 is back at the standard")
end)

T.check("the file is anonymous and its rows are short enough", function()
    for _, line in ipairs(T.file(file())) do
        T.ok(#line <= 259, "length: " .. #line)
        for _, d in pairs(lobby) do T.ok(not line:find(d.name:match("^[^#]+"), 1, true), "a name in " .. line) end
        T.ok(not line:find("key.summons,Q", 1, true), "somebody's key in " .. line)
    end
end)
T.sync(13, "ffset", "camera.observer=auto"); T.sync(14, "ffset", "camera.observer=auto")
T.sync(13, "ffuse", thing("page.credits"))
T.leave(2)
T.advance(12)
T.check("the bot never counts, and who leaves still does", function()
    T.eq(rows("option"), "camera.observer,auto,1 pool.keep,150,1 pool.keep,500,1 vote.pool,allow,1", "options")
    T.eq(rows("did"), "key.hero.skill1,1 page.game,3 use.skill,1", "what people did")
end)
T.check("the pages of both windows are counted under names that outlive their labels", function()
    for _, page in ipairs({ "game", "end_screen", "hotkeys", "whats_new", "skins", "skins_heroes", "skins_help" }) do thing("page." .. page) end
end)
local writes = T.writes(file())
T.advance(60)
T.check("it is written only when a number changed", function() T.eq(T.writes(file()), writes, "writes") end)
