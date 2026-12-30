-- Shared steps and checks of the game-mode scenarios (scenarios/*_mode_*.lua): the host's game-type dialog, the
-- all-player dialog votes (Public pooling + hero mode, Pro colossal waves), Private colossals, taverns, and the gold
-- pool / trading rules of each mode.
--   local M = require("modes")
local M = {}

-- The host's game-type dialog, in the order the buttons are shown.
local BUTTONS = {
    ["799x"] = { pub = 1, pro = 2, inhouse = 3 },
    solo = { normal = 1, ["4k"] = 2 },
}
local HERO_MODE = { SD = "Single Draft (SD)", AR = "All Random (AR)", AP = "All Pick (AP)" }
local POOL_THRESHOLD = "TRIGSTR_1683"   -- pool dialog: set the gold kept back
local POOL_CANCEL = "TRIGSTR_1684"
local THRESHOLD_150 = "TRIGSTR_1674"    -- threshold dialog, third button: keep 150

M.TRADING_LOCKED = MAP_LOCK_RESOURCE_TRADING
M.TRADING_ALLIES_ONLY = MAP_RESOURCE_TRADING_ALLIES_ONLY

--- The 1-based slot of the map's chosen host (799X: Teal when active human, else first active human; Solo: slot 1).
function M.hostSlot()
    if udg_Host then return GetConvertedPlayerId(udg_Host) end
    return 1
end

--- Active human slots (1..12) in the current lobby.
function M.activeHumans()
    local out = {}
    for slot = 1, 12 do
        local p = ConvertedPlayer(slot)
        if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(p) == MAP_CONTROL_USER then
            out[#out + 1] = slot
        end
    end
    return out
end

--- Boots the standard lobby (three players on the main map: 1 and 2 allied, 4 the enemy; four on Solo) and
--- waits until the host's dialog is up.
function M.boot(lobby)
    if lobby then T.lobby(lobby) else T.lobby() end
    T.boot()
    T.advance(2)
end

--- The host picks game type `mode` in the dialog (799X "pub", "pro", "inhouse"; Solo "normal", "4k"), or picks
--- nothing for "afk" (the map's AFK default starts the game about 11 s in: follow with M.untilStarted).
function M.pick(mode)
    if mode == "afk" then T.advance(5) return end
    local h = M.hostSlot()
    T.click(h, T.buttons(h)[BUTTONS[T.map][mode]])
    T.advance(0.1)                          -- the next dialog opens on a short timer (if any)
end

--- Public Vote 1: `slot` votes for pooling (`true` = Allow Pooling, `false` = No Pool).
function M.votePool(slot, allow)
    local noPoolDefault = FF_CFG_POOLING_PUB_OPEN_S and FF_CFG_POOLING_PUB_OPEN_S < 0
    local label
    if noPoolDefault then
        label = allow and "Allow Pooling" or "No Pool (Default)"
    else
        label = allow and "Allow Pooling (Default)" or "No Pool"
    end
    T.click(slot, label)
    T.advance(0)
end

--- Public Vote 2: `slot` votes for hero mode `kind` ("SD", "AP", "AR").
function M.voteHero(slot, kind)
    T.click(slot, HERO_MODE[kind])
    T.advance(0)
end

--- Pro Vote: `slot` votes for `waves` (5 or 10) colossal waves.
function M.voteProColos(slot, waves)
    T.click(slot, waves == 5 and "5 Waves" or "10 Waves (Default)")
    T.advance(0)
end

--- Private / Tournament: whether the host is asked about colossals; picks `choice` ("off" or 1..10, default "off").
function M.pickPrivateColos(choice)
    local h = M.hostSlot()
    local buttons = T.buttons(h)
    if #buttons == 0 then return false end
    local label = (choice == nil or choice == "off" or choice == 0) and "Colossals Off" or tostring(choice)
    T.click(h, label)
    T.advance(0.1)
    return true
end

--- Convenience: host picks Public and every active human votes `allowPool` (bool) and `heroKind` ("SD"/"AP"/"AR"),
--- triggering early-finish immediately.
function M.startPub(allowPool, heroKind)
    M.pick("pub")
    for _, slot in ipairs(M.activeHumans()) do
        M.votePool(slot, allowPool)
        M.voteHero(slot, heroKind or "SD")
    end
end

--- Convenience: host picks Pro and every active human votes `waves` (default 10), triggering early-finish immediately.
function M.startPro(waves)
    M.pick("pro")
    for _, slot in ipairs(M.activeHumans()) do
        M.voteProColos(slot, waves or 10)
    end
end

--- How often the game has started (Start_game ran).
function M.starts() return GetTriggerExecCount(gg_trg_Start_game) end

--- Advances in small steps until the game starts, at most `limit` seconds; returns whether it started. Stops
--- right at the start, before any income, so the players' gold is the mode's start gold.
function M.untilStarted(limit)
    local waited = 0
    while M.starts() == 0 and waited < limit do
        T.advance(0.25)
        waited = waited + 0.25
    end
    return M.starts() > 0
end

--- The neutral units of type `code` (taverns, shops).
function M.neutral(code)
    local out = {}
    for slot = 25, 28 do
        for _, u in ipairs(T.unitsOf(slot, code)) do out[#out + 1] = u end
    end
    return out
end

--- The heroes a shop has in stock, as codes.
function M.heroesIn(shop)
    local out = {}
    for _, code in ipairs(T.stock(shop)) do
        if IsHeroUnitId(T.id(code)) then out[#out + 1] = code end
    end
    return out
end

--- Whether `shop` has unit `code` (a hero, Random Hero) in stock.
function M.stocks(shop, code)
    for _, have in ipairs(T.stock(shop)) do if have == code then return true end end
    return false
end

--- Check: no tavern sells two heroes of one Single Draft category (each category has its own button) and nothing
--- pages: no "Next page" unit anywhere.
function M.checkNoClash(taverns)
    for _, t in ipairs(taverns) do
        local cats = {}
        for _, h in ipairs(M.heroesIn(t)) do
            local cell = Tavern_Cell(HeroPick_Category(FourCC(h)))
            T.ok(not cats[cell], "one hero per button: " .. h)
            cats[cell] = true
        end
        T.ok(not M.stocks(t, "hTNP"), "no Next page button")
        T.ok(#T.stock(t) <= 12, "at most 12 buttons")
    end
end

--- Check: hero mode `kind` sells heroes and slot 1 can buy one. Single Draft: each team a Hero Tavern (nTDP) and a
--- Carry Tavern (nTDC); All Pick ("AP"): every hero in play at once in the nine taverns of the tavern area. Random
--- Hero is for sale in Public games only.
function M.checkTaverns(kind, check)
    local run = check or T.check
    run(kind .. " taverns stand and sell heroes", function()
        T.advance(0.5)
        local taverns = kind == "AP" and M.neutral("n01A") or M.neutral("nTDP")
        if kind == "AP" then
            T.eq(#taverns, 9, "nine All Pick taverns")
            T.eq(#M.neutral("nTDP"), 0, "no team tavern")
            local heroes = 0
            for _, t in ipairs(taverns) do heroes = heroes + #M.heroesIn(t) end
            local inPlay = 0
            for i = 1, udg_total_hero_count do
                if HeroPick_InPlay(udg_hero_type[i]) then inPlay = inPlay + 1 end
            end
            T.eq(heroes, inPlay, "every hero in play for sale at once")
            T.eq(M.stocks(udg_real_shop[21], "hTRZ"), FF_IsPublicGame(), "Random Hero on the last tavern in Public games")
        else
            T.ok(#taverns > 0, "a Hero Tavern stands")
            T.eq(#M.neutral("nTDC"), #taverns, "a Carry Tavern next to each")
            taverns = { table.unpack(taverns) }
            for _, c in ipairs(M.neutral("nTDC")) do taverns[#taverns + 1] = c end
        end
        M.checkNoClash(taverns)
        local tavern, heroes = nil, {}
        for _, t in ipairs(taverns) do
            if #M.heroesIn(t) > 0 then tavern, heroes = t, M.heroesIn(t) break end
        end
        T.ok(tavern, "a tavern has heroes in stock")
        local buyer = T.unitsOf(1, "eTWP")[1] or T.unitsOf(1, "h01G")[1] or T.unitsOf(1)[1]
        T.ok(tavern and T.buyUnit(buyer, tavern, heroes[1]) ~= nil, "slot 1 buys a hero")
    end)
end

--- Check (Pro and Private games): no tavern offers Random Hero, and one bought anyway gives slot 1 nothing and says why.
function M.checkNoRandomHero()
    T.check("Random Hero is not part of this game", function()
        T.ok(not FF_IsPublicGame(), "not a Public game")
        for _, code in ipairs({ "nTDP", "nTDC", "n01A" }) do
            for _, t in ipairs(M.neutral(code)) do T.ok(not M.stocks(t, "hTRZ"), "no Random Hero in " .. code) end
        end
        local carry = Tavern_CarryShop[udg_teamnumber[1]]
        local buyer = T.unitsOf(1, "eTWP")[1] or T.unitsOf(1, "h01G")[1]
        if carry and buyer then
            local hero = udg_herO[1]
            T.buyUnit(buyer, carry, "hTRZ")
            T.advance(0.5)
            T.eq(udg_herO[1], hero, "slot 1 got no hero")
            T.eq(T.saw(1, "Random Hero is only part of Public games"), 1, "slot 1 is told why")
        end
    end)
end

--- Check (per-player taverns, the 799x-pertav variant): each of `slots` has an own draft tavern (Tavern_HeroShop[4 + slot])
--- with heroes for sale and their wisp, and no team tavern stands.
function M.checkPlayerTaverns(kind, slots)
    T.check(kind .. ": every player has an own draft tavern with heroes", function()
        T.advance(0.5)
        T.eq(#M.neutral("nTDP"), #slots, "Hero Taverns")
        T.eq(#M.neutral("nTDC"), #slots, "Carry Taverns")
        for _, slot in ipairs(slots) do
            local tavern = Tavern_HeroShop[4 + slot]
            T.ok(tavern, "slot " .. slot .. "'s tavern")
            T.ok(tavern and #M.heroesIn(tavern) > 0, "slot " .. slot .. "'s tavern has heroes")
            local carry = Tavern_CarryShop[4 + slot]
            T.ok(carry and M.stocks(carry, "hTRZ") == FF_IsPublicGame(), "slot " .. slot .. "'s Carry Tavern (Random Hero in Public games)")
            T.ok(T.unitsOf(slot, "eTWP")[1], "slot " .. slot .. "'s wisp")
        end
        for team = 1, 4 do T.ok(Tavern_HeroShop[team] == nil, "no tavern of team " .. team) end
    end)
end

--- Whether `shop` has hero `code` in stock.
function M.sells(shop, code)
    for _, have in ipairs(M.heroesIn(shop)) do if have == code then return true end end
    return false
end

--- Check (Solo): each of `slots` has own taverns (`n02I`) with heroes for sale.
function M.checkOwnTaverns(slots)
    T.check("every player has own taverns with heroes", function()
        for _, slot in ipairs(slots) do
            local heroes = 0
            for _, t in ipairs(T.unitsOf(slot, "n02I")) do heroes = heroes + #M.heroesIn(t) end
            T.ok(heroes > 0, "heroes for sale to slot " .. slot)
        end
    end)
end

--- The modes row of ff_result as { key = value }, or nil.
function M.modes()
    local r = T.rows(T.dataFile("ff_result"), "modes")[1]
    return r and r.kv
end

--- Check: the modes row has every key/value of `want`.
function M.checkModes(want, check)
    local keys = {}
    for k in pairs(want) do keys[#keys + 1] = k end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(want[k]) end
    local run = check or T.check
    run("modes row: " .. table.concat(parts, " "), function()
        local m = M.modes()
        T.ok(m, "modes row written")
        for _, k in ipairs(keys) do T.eq(m and m[k], want[k], k) end
    end)
end

--- Plays on until pooling is open (FFR4_PoolingAllowed: -pool, F3 and the Leaver Gold bar), at most 300 s; errors
--- when it never opens.
function M.untilPoolOpen()
    for _ = 1, 300 do
        if FFR4_PoolingAllowed() then return end
        T.advance(1)
    end
    error("pooling never opened", 2)
end

--- `slot` types -pool; returns the buttons of the pool dialog it opened (empty when the map refused).
function M.openPool(slot)
    T.chat(slot, "-pool")
    T.advance(0)
    return T.buttons(slot)
end

--- `from` autopools to ally `to` through the map's dialog, then the map's 2 s pool timer runs with `gold` on
--- `from`; returns what `from` and `to` hold afterwards. Errors when the dialog does not open.
function M.autopool(from, to, gold)
    M.openPool(from)
    T.click(from, GetPlayerName(T.player(to)))
    T.gold(from, gold)
    local before = T.gold(to)
    T.advance(2.5)
    return T.gold(from), T.gold(to) - before
end

--- `slot` sets the gold the autopool keeps back to 150 through the pool dialog.
function M.keep150(slot)
    M.openPool(slot)
    T.click(slot, POOL_THRESHOLD)
    T.advance(0)
    T.click(slot, THRESHOLD_150)
    T.advance(0)
end

--- Closes the pool dialog of `slot` if it is open.
function M.closePool(slot)
    for _, b in ipairs(T.buttons(slot)) do
        if b == POOL_CANCEL then T.click(slot, b) T.advance(0) return end
    end
end

--- Check: `-pool` opens the pool dialog (`open`) or is refused; `check` as in M.checkTaverns.
function M.checkPoolDialog(open, when, check)
    local run = check or T.check
    run(when .. ": -pool " .. (open and "opens the pool dialog" or "is refused"), function()
        local buttons = M.openPool(1)
        if open then
            T.ok(#buttons > 0, "pool dialog shown")
        else
            T.eq(#buttons, 0, "pool dialog buttons")
        end
        M.closePool(1)
    end)
end

--- Check: slot 1's autopool moves its gold to ally slot 2, and no gold is made or lost on the way.
function M.checkAutopool(when, check)
    local run = check or T.check
    run(when .. ": autopool moves the gold to the ally", function()
        local left, moved = M.autopool(1, 2, 1000)
        T.eq(left, 0, "gold left with slot 1")
        T.eq(moved, 1000, "gold arrived at slot 2")
    end)
end

--- Check: gold trading through the Allies menu is open (or locked) right now. It opens with pooling (799X: when no
--- per-teammate pooling limit is set, the default).
function M.checkTradingOpen(open, when, check)
    local run = check or T.check
    local menuOpen = open
    run(when .. ": the Allies menu's gold trading " .. (menuOpen and "open" or "locked"), function()
        T.eq(T.mapFlag(M.TRADING_LOCKED), not menuOpen, "trading locked")
    end)
end

--- Check: gold can be traded to allies only (or to anybody) right now.
function M.checkAlliesOnly(on, when, check)
    local run = check or T.check
    run(when .. ": gold trading " .. (on and "with allies only" or "not limited to allies"), function()
        T.eq(T.mapFlag(M.TRADING_ALLIES_ONLY), on, "allies only")
    end)
end

--- Check: the game has started exactly once, and slot 1 got `gold` start gold.
function M.checkStart(gold, startGold, check)
    local run = check or T.check
    run("the game starts once, with start gold " .. startGold, function()
        T.eq(M.starts(), 1, "game starts")
        T.eq(gold, startGold, "start gold of slot 1")
    end)
end

--- Checks of pooling-enabled Pub/Pro gold rules: -pool and the autopool stay locked for 230 s, then open between
--- allies, and PBI is inactive. The players pick heroes first: without one they are removed before pooling opens.
function M.checkPoolAfter230()
    T.pickHeroes()
    T.check("pooling-enabled: PBI is inactive", function()
        T.eq(PBI_Active(), false, "PBI_Active")
    end)
    T.advance(10)
    M.checkTradingOpen(false, "10 s in")
    M.checkPoolDialog(false, "10 s in")
    T.advance(225)
    M.checkTradingOpen(true, "after 230 s")
    M.checkAlliesOnly(true, "after 230 s")
    M.checkPoolDialog(true, "after 230 s")
    M.checkAutopool("after 230 s")
end

--- Checks of No-Pool Pub rules: -pool stays refused even after 240 s, and PBI stays active.
function M.checkNoPool()
    T.check("no-pool: PBI is active", function()
        T.eq(PBI_Active(), true, "PBI_Active")
    end)
    T.advance(10)
    M.checkTradingOpen(false, "10 s in")
    M.checkPoolDialog(false, "10 s in")
    T.advance(235)
    M.checkTradingOpen(false, "after 245 s")
    M.checkPoolDialog(false, "after 245 s")
end

return M
