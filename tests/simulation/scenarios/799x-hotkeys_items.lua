-- Items used by the player's own keys: at once, or on the target of the next click. The keys are in ff-config.txt;
-- slot 2 is a person at another computer, whose key and click arrive as messages.
local lobby = T.defaultLobby()
T.lobby(lobby, 1)
T.putFile("ff-config.txt", "1650|K1" .. "000000000000" .. "087081068070074075")   -- items: W Q D F J K
T.aimedItems("stwp", "I024")
T.boot()
T.pickHeroes()
T.advance(5)

local hero, other = udg_herO[1], udg_herO[2]
for _, u in ipairs({ hero, other }) do for s = 0, 5 do UnitRemoveItem(u, UnitItemInSlot(u, s)) end end
local portal, potion, rod = UnitAddItemById(hero, FourCC("stwp")), UnitAddItemById(hero, FourCC("pghe")), UnitAddItemById(hero, FourCC("I024"))
local foe = T.unit(4, T.footman(), 1000, 1000)
local near = T.unit(4, T.footman(), 1040, 1000)
local used = {}
local seen = CreateTrigger()
TriggerRegisterPlayerUnitEvent(seen, T.player(1), EVENT_PLAYER_UNIT_USE_ITEM, nil)
TriggerRegisterPlayerUnitEvent(seen, T.player(2), EVENT_PLAYER_UNIT_USE_ITEM, nil)
TriggerAddAction(seen, function()
    used[#used + 1] = { item = GetManipulatedItem(), target = GetSpellTargetUnit(), x = GetSpellTargetX(), by = GetTriggerUnit() }
end)
-- a click selects what is under the mouse, so the hero is selected again for every key
local function press(key) used = {}; T.selectOnly(hero); T.key(1, key); T.advance(0.5) end

press(OSKEY_Q)
T.check("an item without a target is used at once", function()
    T.eq(#used, 1, "uses"); T.ok(used[1].item == potion, "the potion in place 2")
end)
UnitAddItemById(hero, FourCC("pghe")); used = {}
T.key(1, OSKEY_Q, false, 4); T.advance(0.5)
T.check("a key held down uses the item once", function() T.eq(#used, 1, "uses") end)
press(OSKEY_J)
T.check("an empty place does nothing", function() T.eq(#used, 0, "uses") end)

press(OSKEY_D)
T.check("an item with a target waits, and the player is told", function()
    T.eq(#used, 0, "uses"); T.eq(T.saw(1, "Click the target"), 1, "message")
end)
T.mouse(1, 0, 0, nil); T.advance(0.5)
T.check("a click on the game's panels is no target", function() T.eq(#used, 0, "uses") end)
T.mouse(1, 1020, 1000, near); T.advance(0.5)
T.check("the click takes the unit under the mouse, not the nearest one", function()
    T.eq(#used, 1, "uses"); T.ok(used[1].item == rod and used[1].target == near, "the rod on the right footman")
end)
T.check("after the click the hero is selected, not the target", function()
    T.ok(IsUnitSelected(hero, T.player(1)), "the hero"); T.ok(not IsUnitSelected(near, T.player(1)), "the footman")
end)
T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("the next click is an ordinary one", function()
    T.eq(#used, 1, "uses"); T.ok(IsUnitSelected(foe, T.player(1)), "it selects the footman")
end)

local troop = T.unit(1, T.footman(), 900, 1000)
T.selectOnly(hero); SelectUnit(troop, true); used = {}
T.key(1, OSKEY_D); T.advance(0.5); T.mouse(1, 1000, 1000, foe); T.advance(0.5)
T.check("troops that were selected with the hero are selected again", function()
    T.eq(#used, 1, "uses"); T.ok(IsUnitSelected(hero, T.player(1)), "the hero"); T.ok(IsUnitSelected(troop, T.player(1)), "the troop"); T.ok(not IsUnitSelected(foe, T.player(1)), "not the target")
end)
RemoveUnit(troop)

T.itemNeedsUnit("I024")
press(OSKEY_D); T.mouse(1, 1030, 1000, nil); T.advance(0.5)
T.check("an item for units takes the nearest one when the mouse has just missed it", function()
    T.eq(#used, 1, "uses"); T.ok(used[1].target == near, "the nearer footman")
end)
press(OSKEY_D); T.mouse(1, 1400, 1000, nil); T.advance(0.5)
T.check("and nobody far away", function() T.eq(#used, 0, "uses") end)
T.itemNeedsUnit("I024", false)

press(OSKEY_D); T.mouse(1, 2000, 2000, nil); T.advance(0.5)
T.check("without a unit the place counts", function() T.eq(#used, 1, "uses"); T.eq(used[1].x, 2000, "x") end)
press(OSKEY_D); T.mouse(1, 1020, 1000, nil, true); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("a right click gives up", function() T.eq(#used, 0, "uses") end)
for _, key in ipairs({ OSKEY_ESCAPE, OSKEY_P }) do
    press(OSKEY_D); T.key(1, key); T.advance(0.5); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
    T.check("Esc and every other key the map hears give up, " .. tostring(key.value or key), function() T.eq(#used, 0, "uses") end)
end
press(OSKEY_D); press(OSKEY_D); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("the same key again gives up", function() T.eq(#used, 0, "uses") end)
press(OSKEY_D); T.advance(7); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("a click long after the key uses nothing", function() T.eq(#used, 0, "uses") end)
press(OSKEY_D); SetUnitOwner(hero, T.player(2), true); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("a hero that changed hands uses nothing for its former player", function() T.eq(#used, 0, "uses") end)
SetUnitOwner(hero, T.player(1), true)
local image = T.illusion(1, "H005", hero.x + 50, hero.y)
image.hero = true
T.select(1, hero); T.select(1, image); T.advance(0.3)
T.check("with a mirror image in the selection the keys act for the real hero", function() T.ok(FF_SL_Hero(1) == hero, "the hero") end)
RemoveUnit(image)
press(OSKEY_D); UnitRemoveItem(hero, rod); T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("an item that is gone is not used", function() T.eq(#used, 0, "uses") end)

press(OSKEY_W)
T.check("the town portal offers both ways", function() T.eq(T.saw(1, "press the key again to go home"), 1, "message") end)
T.key(1, OSKEY_W); T.advance(0.5)
T.check("its key pressed twice takes the hero home", function()
    T.eq(#used, 1, "uses"); T.ok(used[1].item == portal and used[1].target == udg_base[1], "the own base")
end)

press(OSKEY_W); T.advance(8); press(OSKEY_W)
T.check("a portal key pressed long ago is forgotten: the next one starts again", function() T.eq(#used, 0, "uses") end)
T.key(1, OSKEY_W); T.advance(0.5)
T.check("and twice still goes home", function() T.eq(#used, 1, "uses") end)

T.selectOnly(foe); used = {}
T.key(1, OSKEY_Q); T.advance(0.5)
T.check("without the hero selected the key does nothing", function() T.eq(#used, 0, "uses") end)

local theirs = UnitAddItemById(other, FourCC("I024"))
used = {}
T.sync(2, "ffitem", "0"); T.advance(0.5)
T.mouse(1, 1020, 1000, foe); T.advance(0.5)
T.check("another player's item does not wait for this player's click", function() T.eq(#used, 0, "uses") end)
T.mouse(2, 1020, 1000); T.sync(2, "ffaim", "0"); T.advance(0.5)
T.check("another player's key and click count in this game, for their own hero", function()
    T.eq(#used, 1, "uses"); T.ok(used[1].by == other and used[1].item == theirs, "slot 2's hero"); T.ok(used[1].target, "on a unit")
end)
used = {}
T.sync(2, "ffitem", "9"); T.sync(2, "ffitem", "x"); T.sync(2, "ffaim", "5000"); T.sync(2, "ffaim", ""); T.advance(0.5)
T.check("made-up messages use nothing by a click that never was", function()
    for _, u in ipairs(used) do T.ok(u.target == nil, "no target") end
end)
