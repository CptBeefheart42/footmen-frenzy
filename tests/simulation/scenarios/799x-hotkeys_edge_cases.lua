-- Extra edge-case coverage for the Hotkeys feature (51o-settings-hotkeys.j, 51m-settings-items.j, 51c-settings-store.j):
-- saved keys work right after boot without opening Settings, Alt+key vs plain key isolation, held-key debounce,
-- special-key/overridden-place skills, summons filter exclusions, and Alt-combo map keys.
local M = require("modes")
-- ff-config.txt: K1 uses 3 digits per key with Alt offset 256 (FF_KN_ALT = 256):
-- skill1=Q(081), skill2=Alt-Q(337), skill3=W(087), skill4=E(069), item1=Alt-Num5(357)
local CONFIG = "1650|K1" .. "081" .. "337" .. "087" .. "069" .. "357" .. "000000000000000"
T.putFile("ff-settings.txt", "FFS1;key.clear=J;key.pool=G;key.summons=H")
T.putFile("ff-config.txt", CONFIG)

M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

local hero = udg_herO[1]
for s = 0, 5 do UnitRemoveItem(hero, UnitItemInSlot(hero, s)) end
local potion = UnitAddItemById(hero, FourCC("pghe"))
local usedItems = 0
local itemTrig = CreateTrigger()
TriggerRegisterPlayerUnitEvent(itemTrig, T.player(1), EVENT_PLAYER_UNIT_USE_ITEM, nil)
TriggerAddAction(itemTrig, function()
    if GetManipulatedItem() == potion then usedItems = usedItems + 1 end
end)

-- Give hero standard skills in slots 0 and 1, then wait >1s for FF_HK_OnSecond to scan them
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AHds", x = 1, y = 2 } })
T.advance(2)
T.selectOnly(hero)

T.check("saved keys work immediately without opening Settings: plain Q vs Alt-Q are distinct", function()
    local before = #T.forcedKeys()
    T.key(1, OSKEY_Q)
    T.eq(#T.forcedKeys() - before, 1, "plain Q fires once")
    T.eq(T.forcedKeys()[#T.forcedKeys()], "Z", "plain Q -> skill 1 (Z)")

    T.key(1, OSKEY_Q, true)
    T.eq(#T.forcedKeys() - before, 2, "Alt-Q fires once")
    T.eq(T.forcedKeys()[#T.forcedKeys()], "X", "Alt-Q -> skill 2 (X)")
end)

T.check("a held skill key fires only once until released", function()
    local before = #T.forcedKeys()
    T.key(1, OSKEY_Q, false, 5)
    T.eq(#T.forcedKeys() - before, 1, "5 key-down repeats -> 1 ForceUIKey")
end)

T.check("saved Alt-Num5 uses item 1 without opening Settings", function()
    usedItems = 0
    T.key(1, OSKEY_NUMPAD5)
    T.advance(0.5)
    T.eq(usedItems, 0, "plain Num5 does not trigger Alt-Num5")

    T.key(1, OSKEY_NUMPAD5, true)
    T.advance(0.5)
    T.eq(usedItems, 1, "Alt-Num5 uses item 1")
end)

T.check("special-key and overridden-place skills (FF_HK_LoadKeys) map to their real keys", function()
    T.abilities(hero, {
        { code = "A00P", x = 0, y = 1 }, -- overridden to place 0 -> Z
        { code = "ANms", x = 1, y = 2 }, -- custom key N at place 1
        { code = "A0B6", x = 2, y = 1 }, -- overridden to place 2 -> C
        { code = "A044", x = 3, y = 1 }, -- overridden to place 3 -> V
    })
    T.advance(2)
    local before = #T.forcedKeys()
    T.key(1, OSKEY_Q)       -- skill 1 -> Z
    T.key(1, OSKEY_Q, true) -- skill 2 -> N
    T.key(1, OSKEY_W)       -- skill 3 -> C
    T.key(1, OSKEY_E)       -- skill 4 -> V
    local got = {}
    for i = before + 1, #T.forcedKeys() do got[#got + 1] = T.forcedKeys()[i] end
    T.eq(table.concat(got, " "), "Z N C V", "special and overridden skills")
end)

T.check("saved custom clear-messages key works, and default F2 does not", function()
    local clears = T.textClears()
    T.key(1, OSKEY_F2)
    T.eq(T.textClears() - clears, 0, "F2 no longer clears")
    T.key(1, OSKEY_J)
    T.eq(T.textClears() - clears, 1, "custom J clears messages")
end)

T.check("summons key keeps selection when only excluded summons exist, then selects only valid ones", function()
    local foot = T.unit(1, T.footman(), 0, 0)
    local dead = T.unit(1, "osw1", 10, 0); dead.summoned = true; UnitAddType(dead, UNIT_TYPE_SUMMONED); KillUnit(dead)
    local ward = T.unit(1, "hwtw", 20, 0); ward.summoned = true; UnitAddType(ward, UNIT_TYPE_SUMMONED)
    local locust = T.unit(1, "osw1", 30, 0); locust.summoned = true; UnitAddType(locust, UNIT_TYPE_SUMMONED); UnitAddAbility(locust, FourCC("Aloc"))
    local hidden = T.unit(1, "osw1", 40, 0); hidden.summoned = true; UnitAddType(hidden, UNIT_TYPE_SUMMONED); ShowUnit(hidden, false)

    T.selectOnly(foot)
    T.key(1, OSKEY_H)
    T.eq(#T.selected(), 1, "selection kept when no valid summons")
    T.ok(IsUnitSelected(foot, T.player(1)), "footman still selected")

    local alive = T.unit(1, "osw1", 50, 0); alive.summoned = true; UnitAddType(alive, UNIT_TYPE_SUMMONED)
    T.key(1, OSKEY_H)
    T.eq(#T.selected(), 1, "only the 1 valid summon selected")
    T.ok(IsUnitSelected(alive, T.player(1)), "living summon selected")
    T.ok(not IsUnitSelected(dead, T.player(1)), "dead excluded")
    T.ok(not IsUnitSelected(ward, T.player(1)), "structure excluded")
    T.ok(not IsUnitSelected(locust, T.player(1)), "locust excluded")
    T.ok(not IsUnitSelected(hidden, T.player(1)), "hidden excluded")
end)

T.check("Alt-combo map key (Alt-K for clear messages) fires on release even when Alt is released first", function()
    T.key(1, OSKEY_F9); T.advance(0.2)
    T.clickFrame(1, FF_UI_pageButton[FF_SM_hotkeys]); T.advance(0.2)
    T.clickFrame(1, FF_SC_control[FF_SO_KEY_CLEAR]); T.advance(0.2)
    T.key(1, OSKEY_K, true); T.advance(0.2)
    T.key(1, OSKEY_ESCAPE); T.advance(0.2)

    local clears = T.textClears()
    T.key(1, OSKEY_K)
    T.eq(T.textClears() - clears, 0, "plain K does not trigger Alt-K")
    T.key(1, OSKEY_K, true)
    T.eq(T.textClears() - clears, 1, "Alt-K triggers clear messages")
end)
