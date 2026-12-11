-- The Hotkeys and Stats panels are off by default (project settings ui.hotkeys_panel and ui.stats_panel): the zoom
-- slider stands, but neither the Hotkeys button nor the Stats button is created, and no stats are collected for them.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(5)

T.check("no Hotkeys panel", function()
    T.eq(FF_CFG_UI_HOTKEYS_PANEL, false, "ui.hotkeys_panel is off")
    T.ok(zoom__slider ~= nil, "the zoom slider stands")
    T.eq(spellKeysToggle, nil, "no Hotkeys button")
    T.eq(spellKeysPanel, nil, "no Hotkeys panel")
end)

T.check("no Stats panel", function()
    T.eq(FF_CFG_UI_STATS_PANEL, false, "ui.stats_panel is off")
    T.eq(DPS_Timer, nil, "no Stats refresh")
    T.eq(DPS_Button, nil, "no Stats button")
    T.eq(DPS_Panel, nil, "no Stats panel")
end)
