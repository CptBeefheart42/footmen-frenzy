-- With project.json hotkeys=false: the Hotkeys page is hidden in normal games, and becomes
-- available and fully functional once -debug is enabled.
local M = require("modes")
T.putFile("ff-settings.txt", "FFS1;key.clear=J")
T.putFile("ff-config.txt", "1650|K1" .. "081" .. "000000000" .. "000000000000000000") -- skill1=Q
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

local hero = udg_herO[1]
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 } })
T.advance(2)
T.selectOnly(hero)

T.check("before -debug: Hotkeys button is hidden and saved keys do nothing", function()
    local btn = FF_UI_pageButton[FF_SM_hotkeys]
    T.ok(not T.frameVisible(btn), "button hidden")
    T.eq(btn.text, "Hotkeys", "no (later) suffix")
    local forced = #T.forcedKeys()
    local clears = T.textClears()
    T.key(1, OSKEY_Q); T.key(1, OSKEY_J)
    T.eq(#T.forcedKeys(), forced, "saved skill key inactive before -debug")
    T.eq(T.textClears(), clears, "saved clear key inactive before -debug")
end)

FF_SH_Set(FF_SO_POOL_KEEP, "150"); T.advance(0.2)
T.chat(1, "-debug"); T.advance(2)
T.check("a choice made just before -debug is saved, and the keys stay", function()
    T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=150;key.clear=J", "file")
end)

T.check("after -debug: Hotkeys page appears, saved keys work, and rebinding works", function()
    local btn = FF_UI_pageButton[FF_SM_hotkeys]
    T.eq(btn.visible, true, "button visible in -debug")
    T.eq(btn.enabled, true, "button enabled in -debug")
    T.eq(btn.text, "Hotkeys", "clean Hotkeys label")

    T.selectOnly(hero)
    local forced = #T.forcedKeys()
    T.key(1, OSKEY_Q)
    T.eq(#T.forcedKeys() - forced, 1, "saved skill key Q works in -debug")
    T.eq(T.forcedKeys()[#T.forcedKeys()], "Z", "Q -> Z")

    local clears = T.textClears()
    T.key(1, OSKEY_J)
    T.eq(T.textClears() - clears, 1, "saved clear key J works in -debug")

    -- Open Settings and rebind skill 1 to E on the Hotkeys page
    T.key(1, OSKEY_F9); T.advance(0.2)
    T.ok(T.frameVisible(btn), "button shown on screen when Settings is open")
    T.clickFrame(1, btn); T.advance(0.2)
    T.ok(T.frameVisible(FF_UI_pageFrame[FF_SM_hotkeys]), "Hotkeys page opens")
    T.clickFrame(1, FF_SC_control[FF_SO_HERO_KEYS + 0]); T.key(1, OSKEY_E); T.advance(0.2)
    T.key(1, OSKEY_ESCAPE); T.advance(0.2)

    T.selectOnly(hero)
    forced = #T.forcedKeys()
    T.key(1, OSKEY_E)
    T.eq(#T.forcedKeys() - forced, 1, "rebound skill key E works in -debug")
end)
