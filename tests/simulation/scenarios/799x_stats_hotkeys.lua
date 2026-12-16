-- Model only the panel state and button events. The Warcraft client owns layout and rendering.
local clicked, who
function BlzCreateFrame(_, parent) return {parent=parent, visible=true} end
function BlzCreateFrameByType(_, _, parent) return {parent=parent, visible=true} end
function BlzFrameSetParent(f, parent) f.parent = parent end
function BlzFrameSetVisible(f, flag) f.visible = flag end
function BlzFrameSetText(f, label) f.text = label end
function BlzGetTriggerFrame() return clicked end
function GetTriggerPlayer() return who end
local function click(frame, handler, slot)
    clicked, who = frame, T.player(slot or 1)
    handler()
end
-- Enable both optional switches for this simulation only.
FF_CFG_UI_HOTKEYS_PANEL, FF_CFG_UI_STATS_PANEL = true, true
T.lobby()
T.boot()
T.advance(2)
T.check("Stats is the only entry point and Hotkeys belongs to its panel", function()
    T.eq(DPS_Button.text, "Stats", "button")
    T.eq(spellKeysToggle.text, "Hotkeys", "editor button")
    T.ok(spellKeysToggle.parent == DPS_Panel, "nested button")
    T.ok(not DPS_Panel.visible and not spellKeysPanel.visible, "initially closed")
end)
T.check("only local clicks change the panels", function()
    click(DPS_Button, DPS_Toggle, 2)
    T.ok(not DPS_Panel.visible, "remote click ignored")
    click(DPS_Button, DPS_Toggle)
    T.ok(DPS_Panel.visible and spellKeysToggle.visible, "stats open")
    click(spellKeysToggle, SpellKeysClick)
    T.ok(not DPS_Panel.visible and spellKeysPanel.visible, "editor replaces stats")
    click(spellKeysRows[4], SpellKeysClick)
    T.eq(spellKeysEditing, 4, "inventory binding")
    click(DPS_Button, DPS_Toggle)
    T.eq(spellKeysEditing, -1, "pending edit cancelled")
    T.ok(DPS_Panel.visible and not spellKeysPanel.visible, "stats reopened")
    click(spellKeysToggle, SpellKeysClick)
    click(spellKeysClose, SpellKeysClick)
    T.ok(not DPS_Panel.visible and not spellKeysPanel.visible, "close editor")
end)
T.check("the toggle waits for the stats panel in either initialization order", function()
    local panel, toggle = DPS_Panel, spellKeysToggle
    DPS_Panel = nil
    DPS_AttachHotkeys()
    T.ok(not toggle.visible, "no standalone button")
    DPS_Panel, spellKeysToggle = panel, nil
    DPS_AttachHotkeys()
    spellKeysToggle = toggle
    DPS_AttachHotkeys()
    T.ok(toggle.visible and toggle.parent == panel, "attached when both exist")
end)
