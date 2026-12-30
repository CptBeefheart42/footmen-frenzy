-- Scenario API, part 1: setting up the lobby and playing the game.
--
-- Each helper changes the model the way the engine would and fires the same events, so the map's
-- own triggers and our addons both react as in a real game. Slots are roster slots: 1..12 =
-- Player(0..11); observers sit in 13..24.
local W = ...
local P, s2id = W.P, W.s2id

-- The standard lobbies: three players (two allies and an enemy) on the main map, four sides on Solo.
local DEFAULT_LOBBY = {
    ["799x"] = { [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [4] = { name = "Delta#4444" } },
    solo = { [1] = { name = "Alpha#1111" }, [5] = { name = "Bravo#2222" }, [8] = { name = "Charlie#3333" },
             [12] = { name = "Delta#4444" } },
}

--- A fresh copy of the standard lobby of the map under test (to adjust before T.lobby).
function T.defaultLobby()
    local out = {}
    for slot, d in pairs(DEFAULT_LOBBY[T.map]) do out[slot] = { name = d.name } end
    return out
end

--- Sets the lobby: { [slot] = { name=, team=, computer=bool, observer=bool } } (default: T.defaultLobby()),
--- played from `localSlot` (default 1). An observer watches: IsPlayerObserver is true for them.
function T.lobby(players, localSlot)
    W.lobby = players or T.defaultLobby()
    W.localPlayer = (localSlot or 1) - 1
end

local function applyLobby()
    for slot, d in pairs(W.lobby or {}) do
        local p = P(slot - 1)
        p.name = d.name or p.name
        p.slot = PLAYER_SLOT_STATE_PLAYING
        p.controller = d.computer and MAP_CONTROL_COMPUTER or MAP_CONTROL_USER
        p.controllerLocked = true
        p.observer = d.observer or false
        if d.team then p.team = d.team end
    end
end

--- Starts the game: config() + main() as the game runs them. The lobby's names, slots and
--- controllers win over the map's config, as in a real game where config only describes the slots.
function T.boot()
    applyLobby()
    W.callWith({}, function() config() end, "config")
    applyLobby()
    W.callWith({}, function() main() end, "main")
    T.advance(0)
end

--- The local player's camera bounds: { minx=, miny=, maxx=, maxy= } (nil until the map sets them).
function T.cameraBounds() return W.cameraBounds end

--- The minimap picture the map gave the local player (nil: the map's own).
function T.minimapPicture() return W.minimapPicture end

--- Player of roster slot `slot`.
function T.player(slot) return P(slot - 1) end

--- Synthetic sync RTT in seconds for `slot` (default 0.10; false or negative suppresses echo).
function T.setPlayerRtt(slot, seconds) W.playerRtt[slot] = seconds end

--- A new unit of type `code` for `slot` at x, y (default 0, 0).
function T.unit(slot, code, x, y) return W.newUnit(P(slot - 1), s2id(code), x or 0, y or 0, 0) end
--- The map's footman, the tier-0 unit every base sends (udg_spawn_unit[0]: h060 on 799X, hfoo on Solo).
function T.footman() return T.str(udg_spawn_unit[0]) end

--- A new illusion of type `code` for `slot` (what Wand of Illusion or Mirror Image creates).
function T.illusion(slot, code, x, y)
    local u = T.unit(slot, code, x, y)
    u.illusion = true
    return u
end

--- The living units of `slot`, all of them or only those of type `code`.
function T.unitsOf(slot, code)
    local out = {}
    local id = code and s2id(code)
    for _, u in ipairs(W.allUnits) do
        if u.owner == P(slot - 1) and u.alive and (not id or u.typeId == id) then out[#out + 1] = u end
    end
    return out
end

--- The living units in `group` that wear the colour of `slot`, or all of them.
function T.wearing(group, slot)
    local out = {}
    for _, u in ipairs(group.list) do
        if u.alive and (not slot or u.color == GetPlayerColor(P(slot - 1))) then out[#out + 1] = u end
    end
    return out
end

--- A neutral shop or building of type `code` (for purchases); fails the scenario if there is none.
function T.shop(code)
    local id = s2id(code)
    for slot = 25, 28 do
        for _, u in ipairs(T.unitsOf(slot)) do if u.typeId == id then return u end end
    end
    error("T.shop: no " .. code, 2)
end

--- `victim` dies, killed by `killer` (nil: no killer, like KillUnit).
function T.kill(victim, killer)
    if not victim or not victim.alive then return end
    victim.alive = false
    victim.life = 0
    W.fireUnit("EVENT_PLAYER_UNIT_DEATH", victim, { killer = killer })
    W.fireUnit("EVENT_UNIT_DEATH", victim, { killer = killer })
end

--- `slot` types `msg`. A registration matches the whole message (exact) or any part of it.
function T.chat(slot, msg)
    local p = P(slot - 1)
    for _, r in ipairs(W.regsOf("EVENT_PLAYER_CHAT")) do
        if r.player == p then
            local hit
            if r.exact then hit = (msg == r.text) else hit = (r.text == "" or msg:find(r.text, 1, true) ~= nil) end
            if hit then W.fireReg(r, { player = p, chat = msg, chatMatched = r.text }) end
        end
    end
end

--- Player `slot` presses and lets go of `key` (an OSKEY_ constant) with no modifier keys.
function T.key(slot, key)
    local p = P(slot - 1)
    for _, down in ipairs({ true, false }) do
        for _, r in ipairs(W.regsOf("PLAYER_KEY")) do
            if r.player == p and r.key == key and (r.meta or 0) == 0 and r.down == down then
                W.fireReg(r, { player = p, key = key, meta = 0, down = down })
            end
        end
    end
end

--- `buyer` buys an item of type `code` at `shop`; the item goes into the buyer's inventory.
function T.buyItem(buyer, shop, code)
    local it = W.newItem(s2id(code), shop and shop.x or 0, shop and shop.y or 0)
    W.giveItem(buyer, it)
    W.fireUnit("EVENT_PLAYER_UNIT_SELL_ITEM", shop, { seller = shop, buyer = buyer, soldItem = it })
    W.fireUnit("EVENT_PLAYER_UNIT_PICKUP_ITEM", buyer, { item = it })
    return it
end

--- `seller` sells item `it` back to `shop`: the engine fires the pawn event and removes the item.
function T.pawnItem(seller, shop, it)
    W.fireUnit("EVENT_PLAYER_UNIT_PAWN_ITEM", seller, { seller = seller, buyer = shop, soldItem = it })
    RemoveItem(it)
end

--- `user` uses item `it` from its inventory.
function T.useItem(user, it)
    W.fireUnit("EVENT_PLAYER_UNIT_USE_ITEM", user, { item = it })
end

--- `unit` picks up ground item `it` (adds to inventory and fires the pickup event).
function T.pickupItem(unit, it)
    UnitAddItem(unit, it)
    return it.holder == unit
end

--- `unit` is ordered to target ground item `it` (default order: `"smart"`); returns the order issued in response (or nil).
function T.orderTargetItem(unit, it, order)
    local before = unit.orders and #unit.orders or 0
    W.fireUnit(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER.name, unit, { orderItem = it, order = OrderId(order or "smart") })
    return unit.orders and #unit.orders > before and unit.orders[#unit.orders] or nil
end

-- Every hero of both maps costs 5 food.
local HERO_FOOD = 5

-- Whether the game sells player `p` one more hero: under its hero limit, with the food for it (the food of
-- anything else is not counted: only heroes cost food on these maps). A hero set to use no food (SetUnitUseFood)
-- still counts for the hero limit.
local function heroAllowed(p)
    local heroes, food = 0, 0
    for _, u in ipairs(W.allUnits) do
        -- a dead hero still counts until it is removed: it can be revived
        if u.owner == p and u.hero and not u.removed and not u.illusion then
            heroes = heroes + 1
            if not u.noFood then food = food + HERO_FOOD end
        end
    end
    local max = GetPlayerTechMaxAllowed(p, s2id("HERO"))
    local cap = GetPlayerState(p, PLAYER_STATE_RESOURCE_FOOD_CAP)
    return (max < 0 or heroes < max) and food + HERO_FOOD <= cap
end

--- `buyer` buys a unit of type `code` at `shop` (a hero at a tavern, a creep, a mercenary). A hero the game would
--- refuse (hero limit or food, as the client checks) is not sold: nil.
---
--- `place` sets the sold unit down elsewhere, as the game does with a hero whose spot at the shop is taken:
--- `{ dx = , dy = }` from the shop, and `late = true` to report the sale before the unit stands there (it waits at
--- the map's corner until after the sale event).
--- The sale takes one off the shop's stock once the event is over, as the game may: a script that restocks inside the
--- event is undone. Nothing comes back by itself (a hero's stock takes an hour in the object data).
function T.buyUnit(buyer, shop, code, place)
    if IsHeroUnitId(s2id(code)) and not heroAllowed(buyer.owner) then return nil end
    place = place or {}
    local x, y = shop.x + (place.dx or 0), shop.y + (place.dy or 0)
    local u
    if place.late then
        u = W.newUnit(buyer.owner, s2id(code), -10000, -10000, 0)
    else
        u = W.newUnit(buyer.owner, s2id(code), x, y, 0)
    end
    W.fireUnit("EVENT_PLAYER_UNIT_SELL", shop, { seller = shop, buyer = buyer, soldUnit = u })
    if place.late and not u.removed then SetUnitPosition(u, x, y) end
    local stocked = shop.stock and shop.stock[s2id(code)]
    if stocked then stocked.current = math.max(stocked.current - 1, 0) end
    return u
end

--- Slot `slot` selects `unit` (any owner's): the selection event goes to the selecting player, as in the game.
function T.select(slot, unit)
    local p = P(slot - 1)
    W.fire("EVENT_PLAYER_UNIT_SELECTED", { unit = unit, player = p }, function(r)
        if r.unit then return r.unit == unit end
        if r.player then return r.player == p end
        return true
    end)
end

--- The 799X taverns that sell to slot `slot` now (its team's or own Hero and Carry Tavern, or All Pick's nine).
local function tavernsOf(slot)
    if udg_selected_mode == 2 then
        local out = {}
        for i = 13, 21 do out[#out + 1] = udg_real_shop[i] end
        return out
    end
    local index = Tavern_Index(slot)
    return { Tavern_HeroShop[index], Tavern_CarryShop[index] }
end

--- 799X: slot `slot` buys hero `code` (any hero for sale when nil) in its taverns with its wisp or All Pick buyer, the
--- way a player does. Returns the hero the picking core gave, or nil when nothing could be bought.
local function buyHero799x(slot, code)
    local buyer = T.unitsOf(slot, "eTWP")[1] or T.unitsOf(slot, "h01G")[1]
    if not buyer then return nil end
    for _, shop in ipairs(tavernsOf(slot)) do
        for _, have in ipairs(shop and T.stock(shop) or {}) do
            local id = s2id(have)
            if IsHeroUnitId(id) and (code == nil or have == code) and HeroPick_Available(HeroPick_TeamOf(slot), id) then
                T.buyUnit(buyer, shop, have)
                return udg_herO[slot]
            end
        end
    end
    return nil
end

--- Slot `slot` picks hero `code`, for a scenario that needs a hero but does not test the pick. 799X: bought in the
--- slot's taverns the way a player does (any hero for sale when `code` is nil), so the purchase counts as the player's
--- activity; when the taverns do not offer it (no game mode yet, another pool) the picking core gives `code` (default
--- H005) without the rules (HeroPick_Grant). Solo: bought at the slot's own tavern, so the map's TP_hero makes it the
--- slot's hero (udg_herO). Returns the hero, or nil.
function T.pickHero(slot, code)
    if T.map == "799x" then
        return buyHero799x(slot, code) or HeroPick_Grant(slot, FourCC(code or "H005"))
    end
    return T.buyUnit(T.unitsOf(slot)[1], T.unitsOf(slot, "n02I")[1], code or "H005")
end

--- Every human player of the lobby picks a hero (T.pickHero): a game that goes on after the mass needs them, or the
--- AFK kick removes the players without one.
function T.pickHeroes()
    for slot, d in pairs(W.lobby or {}) do
        if slot <= 12 and not d.computer and not d.observer then T.pickHero(slot) end
    end
    T.advance(2)
end

--- `passenger` boards `transport`.
function T.board(passenger, transport)
    passenger.transport, passenger.hidden = transport, true
    W.fireUnit("EVENT_PLAYER_UNIT_LOADED", passenger, { transport = transport })
end

--- Nobody can stand at x, y: a transport above it cannot unload.
function T.cliff(x, y) W.cliffs[#W.cliffs + 1] = { x = x, y = y } end

--- Slot `from` ticks or unticks "Share Units" for slot `to` in the Allies menu.
function T.shareUnits(from, to, on)
    SetPlayerAlliance(P(from - 1), P(to - 1), ALLIANCE_SHARED_CONTROL, on)
end

--- `unit` finishes one level of research `code` for its owner.
function T.research(unit, code)
    local id = s2id(code)
    local p = unit.owner
    p.tech[id] = (p.tech[id] or 0) + 1
    W.fireUnit("EVENT_PLAYER_UNIT_RESEARCH_FINISH", unit, { research = id })
end

--- `unit` (a base or tower) finishes upgrading into type `code`.
function T.upgrade(unit, code)
    unit.typeId = s2id(code)
    W.fireUnit("EVENT_PLAYER_UNIT_UPGRADE_FINISH", unit, {})
end

--- `summoner` calls a unit of type `code`. Returns it.
function T.summon(summoner, code)
    local u = W.newUnit(summoner.owner, s2id(code), summoner.x, summoner.y, 0)
    W.fireUnit("EVENT_PLAYER_UNIT_SUMMON", summoner, { summoned = u })
    return u
end

--- `hero` learns one more level of ability `code`.
function T.learn(hero, code)
    local id = s2id(code)
    hero.abilities[id] = true
    hero.abilityLevel[id] = (hero.abilityLevel[id] or 0) + 1
    W.fireUnit("EVENT_PLAYER_HERO_SKILL", hero, { skill = id, skillLevel = hero.abilityLevel[id] })
end

--- `caster` casts ability `code` (on `target`, if any): fires the five spell events in the game's order.
function T.cast(caster, code, target)
    local c = { spell = s2id(code), target = target, tx = target and target.x or 0, ty = target and target.y or 0 }
    for _, ev in ipairs({ "EVENT_PLAYER_UNIT_SPELL_CHANNEL", "EVENT_PLAYER_UNIT_SPELL_CAST", "EVENT_PLAYER_UNIT_SPELL_EFFECT",
        "EVENT_PLAYER_UNIT_SPELL_FINISH", "EVENT_PLAYER_UNIT_SPELL_ENDCAST" }) do
        W.fireUnit(ev, caster, c)
    end
end

--- A projectile of `caster`'s (Transmute, cast with T.cast) reaches `target`: it dies, `caster` the killer. A target
--- that died or was removed while the projectile flew is not hit.
function T.land(caster, target)
    if target and target.alive and not target.removed then T.kill(target, caster) end
end

--- `source` deals `amount` damage to `target` (the damage events only, "damaging" before "damaged" as in the game;
--- life is not reduced). A "damaging" trigger may change the amount (BlzSetEventDamage); the "damaged" events see the
--- changed amount. Returns the amount dealt.
function T.damage(source, target, amount)
    local hit = { amount = amount }
    W.fireUnit("EVENT_PLAYER_UNIT_DAMAGING", target, { source = source, hit = hit })
    W.fireUnit("EVENT_UNIT_DAMAGING", target, { source = source, hit = hit })
    W.fireUnit("EVENT_PLAYER_UNIT_DAMAGED", target, { source = source, hit = hit })
    W.fireUnit("EVENT_UNIT_DAMAGED", target, { source = source, hit = hit })
    return hit.amount
end

--- `attacker` starts an attack on `target` (the "is attacked" events).
function T.attack(attacker, target)
    W.fireUnit("EVENT_PLAYER_UNIT_ATTACKED", target, { attacker = attacker })
    W.fireUnit("EVENT_UNIT_ATTACKED", target, { attacker = attacker })
end

--- `slot` leaves the game.
function T.leave(slot)
    local p = P(slot - 1)
    p.slot = PLAYER_SLOT_STATE_LEFT
    W.fire("EVENT_PLAYER_LEAVE", { player = p }, function(r) return r.player == p end)
end

--- The gold of `slot`; sets it first when `v` is given.
function T.gold(slot, v)
    if v then SetPlayerState(P(slot - 1), PLAYER_STATE_RESOURCE_GOLD, v) end
    return GetPlayerState(P(slot - 1), PLAYER_STATE_RESOURCE_GOLD)
end

--- `from` sends `gold` to `to` through the Allies menu, as the engine does it: the gold moves and the
--- score screen counts it as gold given / received. No script can do this in the real game (there is
--- no tribute native); the e2e `trade` scenario checks the same behaviour on the real client.
function T.tribute(from, to, gold)
    local a, b = P(from - 1), P(to - 1)
    SetPlayerState(a, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(a, PLAYER_STATE_RESOURCE_GOLD) - gold)
    SetPlayerState(b, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(b, PLAYER_STATE_RESOURCE_GOLD) + gold)
    a.score[PLAYER_SCORE_GOLD_GIVEN] = (a.score[PLAYER_SCORE_GOLD_GIVEN] or 0) + gold
    b.score[PLAYER_SCORE_GOLD_RECEIVED] = (b.score[PLAYER_SCORE_GOLD_RECEIVED] or 0) + gold
end

local function shownDialog(p)
    for _, r in ipairs(W.regsOf("DIALOG_CLICK")) do
        if r.dialog and r.dialog.shown[p] then return r.dialog end
    end
end

--- `slot` clicks a dialog button: `which` is the button handle or a part of its text.
--- Player `slot` clicks the custom UI frame `frame` (a button the map made with BlzCreateFrame).
function T.clickFrame(slot, frame)
    if not frame then error("T.clickFrame: no frame", 2) end
    W.fire("FRAME_EVENT", { player = P(slot - 1), frame = frame, frameEvent = FRAMEEVENT_CONTROL_CLICK }, function(r)
        return r.frame == frame and r.frameEvent == FRAMEEVENT_CONTROL_CLICK
    end)
end

--- All custom UI frames in the order the map made them, with kind, template, texture, text, visible, at, width and height.
function T.frames() return W.frames end

--- Returns all non-removed items of `code` (or every non-removed item when omitted).
function T.items(code)
    local out = {}
    local raw = code and s2id(code) or nil
    for _, it in ipairs(W.allItems or {}) do
        if not it.removed and (not raw or it.typeId == raw) then
            out[#out + 1] = it
        end
    end
    return out
end

--- How many UI frames were created under `name` (e.g. "MiniFootsZoomSlider").
function T.frameCount(name)
    return (W.frameCounts and W.frameCounts[name]) or 0
end

--- Whether player `slot` has the point x, y in sight through a running fog modifier of state VISIBLE.
function T.sees(slot, x, y)
    local p = P(slot - 1)
    for _, f in ipairs(W.fogs) do
        local r = f.rect
        if f.on and f.player == p and f.state == FOG_OF_WAR_VISIBLE and r
            and x >= r.minx and x <= r.maxx and y >= r.miny and y <= r.maxy then
            return true
        end
    end
    return false
end

--- Whether the local player sees `frame`: neither it nor a parent frame is hidden.
function T.frameVisible(frame)
    local f = frame
    while f do
        if f.visible == false then return false end
        f = f.parent
    end
    return frame ~= nil
end

function T.click(slot, which)
    local p = P(slot - 1)
    local b = type(which) == "table" and which or nil
    if not b then
        for _, r in ipairs(W.regsOf("DIALOG_CLICK")) do
            local d = r.dialog
            if d and d.shown[p] then
                for _, x in ipairs(d.buttons) do
                    if tostring(x.text):find(which, 1, true) then b = x break end
                end
            end
            if b then break end
        end
    end
    if not b then error("T.click: no shown button matching " .. tostring(which), 2) end
    b.dialog.shown[p] = false
    W.fire("DIALOG_CLICK", { player = p, button = b, dialog = b.dialog }, function(r)
        return r.button == b or r.dialog == b.dialog
    end)
end

--- The button texts of the dialog shown to `slot` right now.
function T.buttons(slot)
    local out = {}
    local d = shownDialog(P(slot - 1))
    for _, x in ipairs(d and d.buttons or {}) do out[#out + 1] = x.text end
    return out
end

--- Runs past the next periodic ff_result write (every 30 s when something changed).
function T.flush() T.advance(31) end
