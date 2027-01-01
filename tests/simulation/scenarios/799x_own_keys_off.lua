-- The page "Hotkeys" is switched off (project.json "menu", "pages"): own keys change nothing in the game, F2 and F3 keep
-- their jobs, and the keys a player saved stay in their files for a version that has the page.
local M = require("modes")
local SETTINGS, CONFIG = "FFS1;pool.keep=150;key.clear=Q;key.pool=G;key.summons=H", "2600|K1081087069000068000000000101337"
T.putFile("ff-settings.txt", SETTINGS); T.putFile("ff-config.txt", CONFIG)
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

local hero = udg_herO[1]
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AHds", x = 1, y = 2 } })
for place = 0, 5 do UnitRemoveItem(hero, UnitItemInSlot(hero, place)) end
UnitAddItemById(hero, FourCC("pghe"))
SetUnitState(hero, UNIT_STATE_LIFE, 100.0)
local wolf = T.unit(1, "osw1")
wolf.summoned = true; UnitAddType(wolf, UNIT_TYPE_SUMMONED)
T.advance(2)
T.selectOnly(hero)

T.check("the saved keys do nothing: no skill, no item, no gold, no summons", function()
    local clears = T.textClears()
    for _, key in ipairs({ OSKEY_Q, OSKEY_W, OSKEY_E, OSKEY_D, OSKEY_G, OSKEY_H, OSKEY_NUMPAD5, OSKEY_F4 }) do
        T.key(1, key); T.key(1, key, true); T.advance(0.2)
    end
    T.eq(#T.forcedKeys(), 0, "skills"); T.eq(#T.sent("ffitem"), 0, "items"); T.eq(T.textClears() - clears, 0, "messages cleared")
    T.ok(IsUnitSelected(hero, T.player(1)), "the hero is still selected"); T.ok(not IsUnitSelected(wolf, T.player(1)), "the wolf is not")
end)
T.check("the map does not listen to letters and numbers, which would reach every player's game", function()
    for _, key in ipairs({ OSKEY_A, OSKEY_Q, OSKEY_Z, OSKEY_NUMPAD0, OSKEY_NUMPAD9, OSKEY_BACKSPACE }) do T.eq(T.listens(key), 0, "listeners") end
    for _, key in ipairs({ OSKEY_F2, OSKEY_F3, OSKEY_F9, OSKEY_ESCAPE }) do T.ok(T.listens(key) > 0, "F2, F3, F9, Esc") end
end)

M.untilPoolOpen(); T.advance(2)
local clears = T.textClears()
T.key(1, OSKEY_F2)
T.check("F2 clears the messages", function() T.eq(T.textClears() - clears, 1, "clears") end)
T.gold(1, 1000); T.gold(2, 0)
T.key(1, OSKEY_F3); T.advance(0)
T.check("F3 asks whom to send gold to", function() T.ok(#T.buttons(1) > 0, "the question") end)
T.click(1, GetPlayerName(T.player(2)))
T.gold(1, 1000); T.key(1, OSKEY_F3); T.advance(1)
T.check("and then sends what is above the reserve", function() T.ok(T.gold(1) < 300, "slot 1 keeps " .. T.gold(1)) end)

FF_SH_Set(FF_SO_POOL_KEEP, "250"); zoom_Set(3000); T.advance(3)
T.check("a save keeps the keys", function()
    T.eq(T.saved("ff-settings.txt"), (SETTINGS:gsub("150", "250")), "ff-settings.txt")
    T.eq(T.saved("ff-config.txt"), (CONFIG:gsub("2600", "3000")), "ff-config.txt")
end)
