-- The desync guard of the settings: one game, played on the computers of two players and an observer who all saved
-- something else, pressed other keys, looked at other pages and wear, try on and hide skins, up to the end screen, which one
-- of them leaves early. Everything the game shares (units, gold, votes, the reserves, the number of objects made, the random
-- numbers) has to be the same on all of them. In the real game any difference throws a player out.
-- A scenario calls it with whether the players switch debug mode on, which turns on their own keys in the running game.
local M = require("modes")
return function(debug)
local KEYS = FF_CFG_MENU_PAGES_HOTKEYS or debug   -- own keys are on
local OWN = "H04T=3"   -- the first player's hero with its own skins, in ff-skins.txt
local FILES = {
    [1] = { "FFS1;pool.keep=150;pool.menu=on;vote.pool=allow;vote.heroes=ap;skin.veil=2;key.pool=G", "2600|K1081000000000087068000000000000" },
    [2] = { "FFS1;pool.keep=500;vote.pool=allow;vote.heroes=ap;endscreen.show=off;skin.others=off;key.summons=H;key.clear=Alt-Q" },
    [14] = { "FFS1;camera.observer=auto", "4000|" },
}
local SHARED = { [1] = { "pool.keep=150", "pool.menu=on", "vote.pool=allow", "vote.heroes=ap", "skin.veil=2", "key.pool=G" },
                 [2] = { "pool.keep=500", "vote.pool=allow", "vote.heroes=ap", "endscreen.show=off", "skin.others=off", "key.summons=H" },
                 [14] = { "camera.observer=auto" } }
if not KEYS then table.remove(SHARED[1]); table.remove(SHARED[2]) end   -- the keys of the files do nothing

-- objects a script makes while the game runs; one made on a single computer throws the others out
local MADE = { "unit", "item", "timer", "trigger", "event", "dialog", "button", "framehandle", "group", "force", "location",
               "boolexpr", "effect", "fogmodifier", "hashtable", "quest" }

-- What every computer has to agree on.
local function state(moment)
    local parts = { moment }
    local function add(name, value) parts[#parts + 1] = name .. "=" .. tostring(value) end
    for slot = 1, 12 do
        add("gold" .. slot, GetPlayerState(Player(slot - 1), PLAYER_STATE_RESOURCE_GOLD))
        add("keep", udg_pool_threshold[slot]); add("to", udg_autopoolto[slot])
        add("vote", tostring(FFVotePoolChoice[slot]) .. "/" .. tostring(FFVoteHeroChoice[slot]))
    end
    for slot = 1, 24 do
        for option = 1, FF_SO_count do
            if FF_SO_shared[option] and FF_SO_Of(slot, option) ~= FF_SO_standard[option] then add(slot .. FF_SO_name[option], FF_SO_Of(slot, option)) end
        end
        add("page", tostring(FF_ES_page[slot - 1]) .. "/" .. tostring(FF_ES_leaves[slot])); add("here", GetHandleId(GetPlayerSlotState(Player(slot - 1))))
        add("camera", FF_oc_mode[slot - 1]); add("skin", FF_SK_Worn(slot, 0, FF_SK_VEILS) .. "/" .. FF_SK_Worn(slot, FF_SK_HeroNamed("H04T"), FF_SK_VEILS) .. "/" .. tostring(FF_SK_trying[slot]))
    end
    add("mode", udg_selected_mode)
    -- each computer reports its use at its own moment, which this test does not imitate: compared at the end only
    if moment == "end" then for i = 1, FF_SU_count do add((FF_SU_name[i]:gsub(" ", "_")), FF_SU_total[i]) end end
    for _, kind in ipairs(MADE) do add(kind, T.made()[kind]) end
    add("random", GetRandomInt(0, 1000000))
    print("STATE " .. table.concat(parts, " "))
end

-- The first player uses a potion and a rod by key: once on the unit under the mouse, once beside it, once too late.
local function useItems(view, send)
    T.aimedItems("I024"); T.itemNeedsUnit("I024")
    local hero = udg_herO[1]
    for place = 0, 5 do UnitRemoveItem(hero, UnitItemInSlot(hero, place)) end
    UnitAddItemById(hero, FourCC("pghe")); UnitAddItemById(hero, FourCC("I024"))
    local foe = T.unit(4, T.footman(), 1000, 1000)
    local function press(key, place)
        if view == 1 then T.selectOnly(hero) end
        T.key(1, key); send(1, "ffitem", tostring(place)); T.advance(0.5)
    end
    local function click(x, unit)
        local n = -1
        T.mouse(1, x, 1000, unit)
        for i = 0, FF_IT_units[1] - 1 do if unit and FF_IT_unit[150 + i] == unit then n = i end end
        send(1, "ffaim", tostring(n)); T.advance(0.5)
    end
    press(OSKEY_W, 0)
    press(OSKEY_D, 1); click(1000, foe)
    press(OSKEY_D, 1); click(1100, nil)
    press(OSKEY_D, 1); T.advance(8)
end

-- The game as the computer of slot `view` sees it.
local function play(view)
    local lobby = T.defaultLobby()
    lobby[1].name = "RJE#11113"
    lobby[14] = { name = "Oscar#1414", observer = true }
    if FILES[view][1] then T.putFile("ff-settings.txt", FILES[view][1]) end
    if FILES[view][2] then T.putFile("ff-config.txt", FILES[view][2]) end
    if view == 1 then T.putFile("ff-skins.txt", "FFK1;" .. OWN) end
    T.lobby(lobby, view)
    T.boot()
    local function send(slot, prefix, data) if slot ~= view then T.sync(slot, prefix, data) end end
    -- a game sends its player's choices in its first moment, and their keys once every game has turned own keys on
    local function sendSaved(keys)
        for _, slot in ipairs({ 1, 2, 14 }) do
            for _, row in ipairs(SHARED[slot]) do if (row:find("key.", 1, true) == 1) == keys then send(slot, "ffset", row) end end
        end
    end
    T.advance(0)
    sendSaved(false); send(1, "ffskin", OWN .. ";")
    T.advance(0.6)
    if debug then T.chat(1, "-debug"); T.advance(0) end
    sendSaved(true)
    T.advance(1.4)
    state("votes")
    M.pick("pub")
    M.votePool(4, true); M.voteHero(4, "AP")
    T.advance(5)
    T.pickHeroes()
    T.advance(5)
    state("heroes")
    for slot = 1, 2 do T.abilities(udg_herO[slot], { { code = "AHhb", x = 0, y = 2 } }) end
    local wolf = T.unit(2, "osw1")
    wolf.summoned = true; UnitAddType(wolf, UNIT_TYPE_SUMMONED)
    -- everybody opens the window, not equally often; the first player turns to the keys, changes one, resets the page
    for _, slot in ipairs({ 1, 2, 14, 1, 1, 14, 14, 14, 14 }) do T.key(slot, OSKEY_F9) end
    if KEYS then
        T.clickFrame(1, FF_UI_pageButton[FF_SM_hotkeys])
        T.clickFrame(1, FF_SC_control[FF_SO_KEY_SUMMONS]); send(1, "ffkey", "1"); T.advance(0.5)
        T.key(1, OSKEY_K); send(1, "ffkey", "0"); send(1, "ffset", "key.summons=K")
        T.advance(1)
    end
    -- skins: both heroes are dressed differently on each computer, by what is worn, hidden and tried on
    for _, slot in ipairs({ 1, 2, 14, 14 }) do T.key(slot, OSKEY_F8) end
    T.unit(1, "H04T"); T.sync(1, "fftry", "4"); T.sync(2, "fftry", "3")
    T.advance(1)
    if udg_herO[view] then T.selectOnly(udg_herO[view]) end
    T.key(1, OSKEY_K); T.key(2, OSKEY_H); T.key(2, OSKEY_Q, true); T.key(1, OSKEY_Q); T.key(1, OSKEY_F4); T.key(2, OSKEY_F2)
    state("keys")
    if KEYS then useItems(view, send) end
    state("items")
    T.key(1, OSKEY_F9)   -- from Skins back to Settings
    if KEYS then T.clickFrame(1, FF_SM_reset); send(1, "ffset", "key.summons=F4"); send(1, "ffset", "key.pool=F3") end
    T.key(14, OSKEY_ESCAPE)
    M.untilPoolOpen()
    T.gold(1, 1000); T.gold(2, 2000)
    T.advance(2)
    T.click(1, GetPlayerName(T.player(2)))
    T.key(2, OSKEY_F3)
    T.advance(3)
    -- what the other computers counted for the usage file
    local DID = { [1] = { "key.key.pool", "key.hero.skill1", "key.key.summons", "zoom", "page.game", "page.hotkeys", "use.skill", "use.item", "use.summons", "use.reset", "key.hero.item1", "key.hero.item2" },
                  [2] = { "page.game", "key.key.summons", "key.key.clear", "use.summons", "use.clear", "use.pool" }, [14] = { "zoom", "page.game" } }
    if not KEYS then
        -- the first player resets the page "Game" instead
        T.clickFrame(1, FF_SM_reset)
        for _, row in ipairs({ "pool.keep=0", "pool.menu=off", "vote.pool=ask", "vote.heroes=ask" }) do send(1, "ffset", row) end
        DID = { [1] = { "zoom", "page.game", "use.reset" }, [2] = { "page.game", "use.clear", "use.pool" }, [14] = { "zoom", "page.game" } }
    end
    for slot, names in pairs(DID) do
        for _, name in ipairs(names) do
            for i = 1, FF_SU_count do if FF_SU_name[i] == name then send(slot, "ffuse", tostring(i)) end end
        end
    end
    T.advance(15)
    state("pool")
    T.leave(4)
    T.advance(8)
    T.key(1, OSKEY_RIGHT); T.key(14, OSKEY_TAB); T.key(14, OSKEY_TAB)
    state("show")
    T.advance(32)
    state("end")
end

if arg[5] then return play(tonumber(arg[5])) end

local runs = {}
for _, view in ipairs({ 1, 2, 14 }) do
    local command = {}
    for _, word in ipairs({ arg[-1], arg[0], arg[1], arg[2], arg[3], arg[4], tostring(view) }) do command[#command + 1] = '"' .. word .. '"' end
    runs[#runs + 1] = { view = view, pipe = assert(io.popen(table.concat(command, " ") .. " 2>&1")) }
end
for _, run in ipairs(runs) do
    run.states, run.trouble = {}, {}
    for line in run.pipe:lines() do
        if line:sub(1, 6) == "STATE " then run.states[#run.states + 1] = line else run.trouble[#run.trouble + 1] = line end
    end
    run.pipe:close()
end
T.check("the game runs to its end on every computer", function()
    for _, run in ipairs(runs) do T.eq(#run.states, 7, "slot " .. run.view .. ": " .. table.concat(run.trouble, " | "):sub(1, 600)) end
end)
for i, run in ipairs(runs) do
    if i > 1 then
        T.check("slot " .. run.view .. "'s computer has the same game as slot 1's", function()
            for n, mine in ipairs(runs[1].states) do
                local theirs = run.states[n] or ""
                if mine ~= theirs then
                    local a, b = {}, {}
                    for word in mine:gmatch("%S+") do a[#a + 1] = word end
                    for word in theirs:gmatch("%S+") do b[#b + 1] = word end
                    for k = 1, math.max(#a, #b) do T.eq(b[k], a[k], a[2] .. ", part " .. k) end
                end
            end
        end)
    end
end
end
