-- End screen + Settings integration:
--   1. Opening the End Screen closes any open Settings/Skins window, hides top-bar buttons, and blocks F9/F8.
--   2. The option "When the game ends" can be chosen and reset; what it does is in 799x_endscreen_leave.
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

T.check("Settings -> End screen defaults to scene and closes/blocks menus during -endscreen", function()
    T.eq(FF_SO_Of(1, FF_SO_END_SCREEN), "scene", "default is scene")
    T.ok(not FF_ES_leaves[1], "slot 1 stays by default")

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

-- a question of the map and the Skins window are open when the game is won
T.key(1, OSKEY_F9); T.advance(0.2)
T.clickFrame(1, FF_UI_pageButton[FF_SM_endScreen]); T.advance(0.2)
T.clickFrame(1, FF_SC_control[FF_SO_END_SCREEN]); T.clickFrame(1, FF_SC_entry[1]); T.advance(0.5)
T.check("the option on the page reaches the game, and Reset takes it back", function()
    T.eq(FF_SC_control[FF_SO_END_SCREEN].text, "Leave after 10 seconds", "what the button says")
    T.eq(FF_SO_Of(1, FF_SO_END_SCREEN), "off", "slot 1")
    T.clickFrame(1, FF_SM_reset); T.advance(0.5)
    T.eq(FF_SO_Of(1, FF_SO_END_SCREEN), "scene", "slot 1 after Reset")
end)
T.key(1, OSKEY_F8); T.advance(0.2)
M.untilPoolOpen(); M.openPool(2)
T.gold(1, 1000)
T.chat(1, "-endgame 1"); T.advance(25)
T.check("nothing of the game stands in front of the real end screen or works behind it", function()
    T.ok(FF_ES_on and FF_ES_stays, "it is on, and stays")
    T.eq(#T.buttons(2), 0, "the pool menu of slot 2")
    T.ok(not T.frameVisible(FF_UI_window[FF_SW_window]), "the Skins window")
    local gold = T.gold(1)
    T.key(1, OSKEY_F8); T.key(1, OSKEY_F3); T.advance(1)
    T.ok(not T.frameVisible(FF_UI_window[FF_SW_window]), "F8 does not open it again")
    T.eq(#T.buttons(1), 0, "F3 asks nothing"); T.eq(T.gold(1), gold, "and sends nothing")
end)
