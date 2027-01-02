-- End screen + Settings integration:
--   1. Opening the End Screen closes any open Settings/Skins window, hides top-bar buttons, and blocks F9/F8.
--   2. Settings -> End screen lets a player opt out ("off") to skip the new end screen and end earlier,
--      while default ("scene") starts on the Winners scene (page 1).
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

T.check("Settings -> End screen defaults to scene and closes/blocks menus during -endscreen", function()
    T.eq(FF_SO_Of(1, FF_SO_END_SCREEN), "scene", "default is scene")
    T.eq(FF_ES_wants[1], true, "slot 1 wants new end screen by default")

    -- Open Settings window, then trigger debug -endscreen
    T.key(1, OSKEY_F9); T.advance(0.2)
    T.ok(T.frameVisible(FF_UI_window[FF_SM_window]), "Settings open before end screen")
    T.chat(1, "-debug"); T.advance(0.5)
    T.chat(1, "-endscreen 1"); T.advance(10)

    T.ok(FF_ES_on, "end screen is active")
    T.ok(not T.frameVisible(FF_UI_window[FF_SM_window]), "Settings closed when end screen opened")
    T.ok(not FF_TB_settingsButton.visible, "Settings top-bar button hidden")
    T.ok(not FF_TB_skinsButton.visible, "Skins top-bar button hidden")

    -- Pressing F9/F8 while end screen is up does not open menus
    T.key(1, OSKEY_F9); T.key(1, OSKEY_F8); T.advance(0.2)
    T.ok(not T.frameVisible(FF_UI_window[FF_SM_window]), "F9 blocked during end screen")

    -- Leave debug end screen -> top-bar buttons restored
    T.clickFrame(1, FF_EP_resume); T.advance(10)
    T.ok(not FF_ES_on, "back to game")
    T.ok(FF_TB_settingsButton.visible, "Settings top-bar button restored")
    T.ok(FF_TB_skinsButton.visible, "Skins top-bar button restored")
end)

T.check("choosing Old end screen in Settings -> End screen skips the new end screen and ends earlier for that player", function()
    -- Slot 1 opens Settings -> End screen and picks "off"; slot 2 keeps default "scene"
    T.key(1, OSKEY_F9); T.advance(0.2)
    T.clickFrame(1, FF_UI_pageButton[FF_SM_endScreen]); T.advance(0.2)
    T.ok(T.frameVisible(FF_UI_pageFrame[FF_SM_endScreen]), "End screen settings page opens")
    T.clickFrame(1, FF_SC_control[FF_SO_END_SCREEN]); T.advance(0.2)
    T.clickFrame(1, FF_SC_entry[1]); T.advance(0.5)
    T.key(1, OSKEY_ESCAPE); T.advance(0.2)

    T.eq(FF_SO_Of(1, FF_SO_END_SCREEN), "off", "slot 1 synced off")
    T.eq(FF_ES_wants[1], false, "slot 1 opted out")
    T.eq(FF_ES_wants[2], true, "slot 2 still wants new end screen")

    -- Trigger real game end (-endgame 1); -killme takes up to 20s + 3s for FF_ES_Open
    T.chat(1, "-endgame 1"); T.advance(25)
    T.ok(FF_ES_stays, "end screen stays open for slot 2")
    T.eq(FF_ES_page[0], 0, "slot 1 skipped the new end screen and ended early")
    T.eq(FF_ES_page[1], 1, "slot 2 starts on Winners scene (page 1)")
end)
