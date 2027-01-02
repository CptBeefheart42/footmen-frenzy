-- Hotkeys compatibility & multi-hero tests:
--   1. Existing 7.9.9-rc6 / Grid players with standard bindings: no letter or numpad key is intercepted; F2/F3 work.
--   2. Selected-hero support (FF_SL_Hero): skill & item hotkeys act on the currently selected owned hero.
--   3. FF_HK_ReadSkills clears stale skill slots when a hero no longer has an ability in a slot.
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

local hero = udg_herO[1]
for s = 0, 5 do UnitRemoveItem(hero, UnitItemInSlot(hero, s)) end
UnitAddItemById(hero, FourCC("pghe"))
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AHds", x = 1, y = 2 } })
T.advance(2)
T.selectOnly(hero)

T.check("7.9.9-rc6 & Grid compat: with standard bindings, no letter or numpad key is intercepted", function()
    local forcedBefore = #T.forcedKeys()
    local itemsBefore = #T.sent("ffitem")
    local clearsBefore = T.textClears()
    local keys = {
        OSKEY_Q, OSKEY_W, OSKEY_E, OSKEY_R,
        OSKEY_A, OSKEY_S, OSKEY_D, OSKEY_F,
        OSKEY_Z, OSKEY_X, OSKEY_C, OSKEY_V,
        OSKEY_M, OSKEY_H, OSKEY_P, OSKEY_O,
        OSKEY_NUMPAD1, OSKEY_NUMPAD2, OSKEY_NUMPAD4, OSKEY_NUMPAD5, OSKEY_NUMPAD7, OSKEY_NUMPAD8,
    }
    for _, k in ipairs(keys) do
        T.key(1, k)
        T.key(1, k, true)
        T.key(1, k, "shift")
    end
    T.eq(#T.forcedKeys(), forcedBefore, "no ForceUIKey calls")
    T.eq(#T.sent("ffitem"), itemsBefore, "no item syncs")
    T.eq(T.textClears(), clearsBefore, "no text clears")
    T.ok(IsUnitSelected(hero, T.player(1)), "hero stays selected")
end)

T.check("7.9.9-rc6 compat: F2 clears messages and F3 sends gold", function()
    local clearsBefore = T.textClears()
    T.key(1, OSKEY_F2)
    T.eq(T.textClears() - clearsBefore, 1, "F2 clears messages")
    M.untilPoolOpen(); T.advance(2)
    udg_autopoolto[1] = 2; FFP_f3Only[1] = true
    T.gold(1, 1000); T.gold(2, 0)
    T.key(1, OSKEY_F3); T.advance(1)
    T.ok(T.gold(2) >= 900, "F3 sends gold: slot 2 has " .. T.gold(2))
end)

-- Bind skill 1 = Q, skill 2 = W, item 1 = Alt-Num5
T.key(1, OSKEY_F9); T.advance(0.2)
T.clickFrame(1, FF_UI_pageButton[FF_SM_hotkeys]); T.advance(0.2)
T.clickFrame(1, FF_SC_control[FF_SO_HERO_KEYS + 0]); T.key(1, OSKEY_Q); T.advance(0.2)
T.clickFrame(1, FF_SC_control[FF_SO_HERO_KEYS + 1]); T.key(1, OSKEY_W); T.advance(0.2)
T.clickFrame(1, FF_SC_control[FF_SO_HERO_KEYS + 4]); T.key(1, OSKEY_NUMPAD5, true); T.advance(0.2)
T.key(1, OSKEY_ESCAPE); T.advance(0.2)

T.check("multi-hero: hotkeys act on the currently selected owned hero", function()
    local secondHero = T.unit(1, "H008", 100, 100)
    for s = 0, 5 do UnitRemoveItem(secondHero, UnitItemInSlot(secondHero, s)) end
    local secondPotion = UnitAddItemById(secondHero, FourCC("pghe"))
    T.abilities(secondHero, { { code = "ANms", x = 0, y = 2 } }) -- custom key N at slot 0

    local usedBy = nil
    local usedItem = nil
    local trig = CreateTrigger()
    TriggerRegisterPlayerUnitEvent(trig, T.player(1), EVENT_PLAYER_UNIT_USE_ITEM, nil)
    TriggerAddAction(trig, function()
        usedBy = GetTriggerUnit()
        usedItem = GetManipulatedItem()
    end)

    T.selectOnly(secondHero); T.select(1, secondHero); T.advance(2)
    local forcedBefore = #T.forcedKeys()
    T.key(1, OSKEY_Q)
    T.eq(#T.forcedKeys() - forcedBefore, 1, "skill 1 fired on second hero")
    T.eq(T.forcedKeys()[#T.forcedKeys()], "N", "used second hero's skill key N, not primary hero's Z")

    T.key(1, OSKEY_NUMPAD5, true); T.advance(0.5)
    T.ok(usedBy == secondHero and usedItem == secondPotion, "item hotkey used item on selected second hero")
end)

T.check("FF_HK_ReadSkills clears stale skill slots when a hero no longer has a skill there", function()
    -- secondHero only has slot 0 (ANms), NOT slot 1; primary hero previously had slot 1 (AHds -> X)
    local forcedBefore = #T.forcedKeys()
    T.key(1, OSKEY_W) -- bound to skill 2 (slot 1)
    T.eq(#T.forcedKeys() - forcedBefore, 0, "no stale ForceUIKey for empty skill slot 1")
end)
