-- The 799X Hotkeys and Stats panels are not present on the RC6 base: the zoom slider stands, and neither panel exists.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(5)

T.check("no Hotkeys panel", function()
    T.ok(zoom__slider ~= nil, "the zoom slider stands")
    T.eq(spellKeysToggle, nil, "no Hotkeys button")
    T.eq(spellKeysPanel, nil, "no Hotkeys panel")
end)

T.check("no Stats panel", function()
    T.eq(DPS_Timer, nil, "no Stats refresh")
    T.eq(DPS_Button, nil, "no Stats button")
    T.eq(DPS_Panel, nil, "no Stats panel")
end)
