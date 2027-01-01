-- A file as full as it can be when the game starts: every option the map knows counts, and the rows of later versions
-- are all there after a save.
local KEYS = FF_CFG_MENU_PAGES_HOTKEYS   -- own keys are on (the variant 799x-hotkeys)
local rows, size = { "FFS1", "pool.keep=150", "pool.menu=on", "vote.pool=allow", "vote.heroes=ap", "key.clear=Alt-Q" }, 90
while size < 1950 do
    rows[#rows + 1] = ("later.option%03d=%s"):format(#rows, ("x"):rep(20))
    size = size + #rows[#rows] + 1
end
rows[#rows + 1] = "key.pool=G"
local text = table.concat(rows, ";")
T.putFile("ff-settings.txt", text)
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(3)

T.check("every row counts, the last one too", function()
    T.ok(#text > 1900 and #text <= 2000, #text .. " characters")
    for name, value in pairs({ ["pool.keep"] = "150", ["pool.menu"] = "on", ["vote.heroes"] = "ap",
                                   ["key.clear"] = KEYS and "Alt-Q" or "F2", ["key.pool"] = KEYS and "G" or "F3" }) do
        T.eq(FF_SO_mine[FF_SO_Find(name)], value, name)
    end
end)
FF_SH_Set(FF_SO_Find("pool.menu"), "off"); T.advance(2)
T.check("a save keeps every row of the later versions, and the keys", function()
    local saved = T.saved("ff-settings.txt") .. ";"
    for _, row in ipairs(rows) do
        if row:find("later", 1, true) or row:find("key.", 1, true) then T.ok(saved:find(";" .. row .. ";", 1, true), row) end
    end
end)
