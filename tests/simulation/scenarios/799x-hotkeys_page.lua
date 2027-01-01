-- The page "Hotkeys" and the player's own keys in the game, as the player at this computer uses them.
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(3)

local function goTo(number) T.clickFrame(1, FF_UI_pageButton[number]); T.advance(0) end
local function control(name) return FF_SC_control[FF_SO_Find(name)] end
local function mine(name) return FF_SO_mine[FF_SO_Find(name)] end
T.key(1, OSKEY_F9); T.advance(1)
FF_SH_Set(FF_SO_POOL_KEEP, "150"); zoom_Set(2200); T.advance(2)

goTo(FF_SM_hotkeys)
local function bind(name, key, alt) T.clickFrame(1, control(name)); T.key(1, key, alt); T.advance(0.2) end
bind("hero.skill1", OSKEY_Q)
bind("hero.item6", OSKEY_NUMPAD5, true)
bind("key.pool", OSKEY_G)
bind("key.summons", OSKEY_Q)
T.check("a clicked button takes the next key", function()
    T.eq(mine("hero.item6"), "Alt-Num5", "item 6")
    T.eq(control("hero.item6").text, "Alt+Num 5", "what the button says")
    T.eq(mine("key.pool"), "G", "send gold")
end)
T.check("a key has one job, and the player is told", function()
    T.eq(mine("key.summons"), "Q", "the new job")
    T.eq(mine("hero.skill1"), "none", "the old one")
    T.ok(FF_SC_keyNote.text:find("another job", 1, true), "the note: " .. FF_SC_keyNote.text)
end)
bind("hero.skill2", OSKEY_S)
T.check("a key the game uses itself works, with a warning", function()
    T.eq(mine("hero.skill2"), "S", "skill 2")
    T.ok(FF_SC_keyNote.text:find("Stop", 1, true), "the note: " .. FF_SC_keyNote.text)
end)
bind("key.pool", OSKEY_BACKSPACE)
T.clickFrame(1, control("hero.skill2")); T.key(1, OSKEY_ESCAPE)
T.check("Backspace gives the standard key, Esc changes nothing and keeps the window open", function()
    T.eq(mine("key.pool"), "F3", "send gold")
    T.eq(mine("hero.skill2"), "S", "skill 2")
    T.ok(T.frameVisible(FF_UI_window[FF_SM_window]), "open")
end)
T.advance(2)
T.clickFrame(1, FF_SM_reset)
T.advance(2)
T.check("reset works for the open page only", function()
    for _, name in ipairs({ "hero.skill2", "hero.item6" }) do T.eq(mine(name), "none", name) end
    T.eq(mine("key.summons"), "F4", "summons")
    T.eq(mine("pool.keep"), "150", "an option of the other page")
    T.eq(T.saved("ff-config.txt"), "2200|K1000000000000000000000000000000", "the keys in the file")
end)

T.key(1, OSKEY_ESCAPE)

-- keys in the game
T.pickHeroes()
local hero = udg_herO[1]
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AOmi", x = 1, y = 2 }, { code = "AHre", x = 3, y = 2 }, { code = "Amov", x = 2, y = 0 } })
T.advance(2)
T.key(1, OSKEY_F9); goTo(FF_SM_hotkeys)
bind("hero.skill1", OSKEY_Q); bind("hero.skill2", OSKEY_W); bind("hero.skill4", OSKEY_E)
T.key(1, OSKEY_ESCAPE)
T.selectOnly(hero)
T.key(1, OSKEY_Q); T.key(1, OSKEY_W); T.key(1, OSKEY_E); T.key(2, OSKEY_Q)
T.check("a player's key presses the game's own key of the skill, for them only", function()
    T.eq(table.concat(T.forcedKeys(), " "), "Z C V", "the keys; the second skill has its own")
end)
local foot = T.unitsOf(1, T.footman())[1] or T.unit(1, T.footman())
T.selectOnly(foot)
T.key(1, OSKEY_Q)
T.check("without the hero selected the key does nothing", function() T.eq(#T.forcedKeys(), 3, "keys") end)

local wolves = { T.unit(1, "osw1"), T.unit(1, "osw1") }
for _, u in ipairs(wolves) do u.summoned = true; UnitAddType(u, UNIT_TYPE_SUMMONED) end
T.key(2, OSKEY_F4)
T.check("another player's F4 leaves my selection alone", function() T.eq(T.selected()[1], foot, "my footman") end)
T.key(1, OSKEY_F4)
T.check("F4 selects my summons and nothing else", function()
    T.eq(#T.selected(), 2, "two units")
    T.ok(IsUnitSelected(wolves[1], T.player(1)) and IsUnitSelected(wolves[2], T.player(1)), "the wolves")
end)
