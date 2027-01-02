-- Every setting in one go, as a player meets them on one computer: in the first match they choose all of them with the mouse,
-- the second one reads the files of the first and has to do what each setting says, the third one is watched as an
-- observer. A new option fails here until it is chosen in the first match.
local M = require("modes")
local again = require("again")
local FILES = { "ff-settings.txt", "ff-config.txt", "ff-skins.txt" }
local KEYS = FF_CFG_MENU_PAGES_HOTKEYS
local NEW_KEYS = { ["hero.skill1"] = "Q", ["hero.skill2"] = "W", ["hero.skill3"] = "E", ["hero.skill4"] = "R", ["hero.item1"] = "T", ["hero.item2"] = "Y",
                   ["hero.item3"] = "U", ["hero.item4"] = "I", ["hero.item5"] = "O", ["hero.item6"] = "K", ["key.clear"] = "J", ["key.pool"] = "G", ["key.summons"] = "H" }
local function key(name) return _G["OSKEY_" .. NEW_KEYS[name]] end
local WINNER, MAKER = "GrynoX#11992", "RJE#11113"   -- owners of skins

local function choose()
    local lobby = T.defaultLobby()
    lobby[1].name = WINNER
    M.boot(lobby); M.startPub(false, "AP"); T.pickHeroes(); T.advance(5)
    local function click(frame) T.clickFrame(1, frame); T.advance(0.2) end
    local function control(name) return FF_SC_control[FF_SO_Find(name)] end
    local function pick(name, label)
        click(control(name))
        for i = 0, FF_SC_ENTRIES - 1 do if T.frameVisible(FF_SC_entry[i]) and FF_SC_entry[i].text == label then return click(FF_SC_entry[i]) end end
        error("no entry " .. label .. " under " .. name)
    end
    local function wear(name)
        for i = 0, FF_SR_TILES - 1 do local place = FF_SR_Place(1, i); if FF_SR_name[place].text:find(name, 1, true) then return click(FF_SR_tile[place]) end end
        error("no skin " .. name)
    end
    local function heroTile(code)
        for i = 0, FF_HT_COLUMNS * FF_HT_ROWS - 1 do if FF_HT_HeroAt(i) == FF_SK_HeroNamed(code) then return FF_HT_tile[i] end end
        error("no hero " .. code)
    end
    T.key(1, OSKEY_F9); T.advance(0.5)
    pick("camera.observer", "Automatic"); click(control("pool.menu")); pick("pool.keep", "150"); pick("vote.pool", "Allow Pooling"); pick("vote.heroes", "All Pick")
    T.slide(FF_GP_zoom, 2600)
    click(FF_UI_pageButton[FF_SM_endScreen]); pick("endscreen.show", "Leave after 10 seconds")
    if KEYS then
        click(FF_UI_pageButton[FF_SM_hotkeys])
        for name in pairs(NEW_KEYS) do click(control(name)); T.key(1, key(name)); T.advance(0.5) end
    end
    T.key(1, OSKEY_F8); T.advance(0.5)
    wear("Halo"); click(control("skin.others"))
    click(FF_UI_pageButton[FF_SW_heroes]); click(heroTile("H04T")); wear("Laurel Wreath")
    T.key(1, OSKEY_ESCAPE); T.advance(3)
    T.check("every setting was changed with the mouse", function()
        for option = 1, FF_SO_count do
            if KEYS or FF_SO_values[option] ~= FF_SO_ANY_KEY then T.ok(FF_SO_mine[option] ~= FF_SO_standard[option], FF_SO_name[option]) end
        end
    end)
    for _, name in ipairs(FILES) do print("FILE " .. name .. " " .. (T.saved(name) or "")) end
end

local function play()
    local lobby = T.defaultLobby()
    lobby[1].name, lobby[2].name = WINNER, MAKER
    M.boot(lobby)
    T.check("camera zoom: the match starts with it", function() T.eq(zoom_Get(), 2600, "zoom"); T.eq(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE), 2600, "camera") end)
    T.sync(2, "ffset", "skin.veil=2")
    M.pick("pub")
    T.check("my vote: both questions are answered", function()
        T.eq(#T.buttons(1), 0, "nothing is asked"); T.eq(FFVotePoolChoice[1], 2, "Allow Pooling"); T.eq(FFVoteHeroChoice[1], 2, "All Pick")
    end)
    for _, slot in ipairs({ 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
    T.advance(5); T.pickHeroes(); T.advance(5)
    local hero = udg_herO[1]
    T.check("skins: the veil for all heroes, the other one for the one hero, and nobody else's", function()
        T.eq(#T.worn(hero, "ffhaloring"), 1, "the Halo"); T.eq(#T.worn(T.unit(1, "H04T")), 0, "a new hero"); T.advance(1)
        T.eq(#T.worn(T.unitsOf(1, "H04T")[1], "fflaurel"), 1, "the one hero's wreath")
        T.ok(#T.worn(udg_herO[2]) > 0, "slot 2 wears something"); T.eq(#T.worn(udg_herO[2], "ffholyveil"), 0, "not on this screen")
    end)
    T.check("the camera for observers does nothing for a player", function() T.eq(FF_oc_mode[0], 0, "camera") end)

    M.untilPoolOpen(); T.advance(2)
    T.gold(1, 1000); T.gold(2, 0)
    T.check("pool menu: it opens by itself", function() T.ok(#T.buttons(1) > 0, "a menu") end)
    T.click(1, GetPlayerName(T.player(2))); T.advance(3)
    T.check("gold I keep: only what is above it is sent", function() T.eq(T.gold(1), 150, "mine"); T.eq(T.gold(2), 850, "the teammate's") end)
    FFP_f3Only[1] = true   -- gold goes out with the key alone, not by itself every second
    T.gold(1, 600); T.advance(3)
    local kept = T.gold(1)
    T.key(1, KEYS and OSKEY_G or OSKEY_F3); T.advance(0)
    T.check("the key that sends gold", function() T.ok(kept >= 600, "nothing is sent before"); T.eq(T.gold(1), 150, "mine") end)
    local clears = T.textClears()
    T.key(1, KEYS and OSKEY_J or OSKEY_F2)
    T.check("the key that clears the messages", function() T.eq(T.textClears() - clears, 1, "times") end)
    local wolf = T.unit(1, "osw1")
    wolf.summoned = true; UnitAddType(wolf, UNIT_TYPE_SUMMONED)
    T.key(1, KEYS and OSKEY_H or OSKEY_F4); T.advance(0.5)
    T.check(KEYS and "the key that selects my summons" or "no key selects my summons while the page is off", function()
        T.eq(IsUnitSelected(wolf, T.player(1)), KEYS, "the wolf is selected")
    end)

    T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AHds", x = 1, y = 2 }, { code = "AHbz", x = 2, y = 2 }, { code = "AHtb", x = 3, y = 2 } })
    for place = 0, 5 do UnitRemoveItem(hero, UnitItemInSlot(hero, place)) end
    for _ = 0, 5 do UnitAddItemById(hero, FourCC("pghe")) end
    local used, seen = nil, CreateTrigger()
    TriggerRegisterPlayerUnitEvent(seen, T.player(1), EVENT_PLAYER_UNIT_USE_ITEM, nil)
    TriggerAddAction(seen, function() used = GetManipulatedItem() end)
    T.advance(2)
    T.check(KEYS and "the keys for skills and items" or "keys for skills and items do nothing while the page is off", function()
        for i, letter in ipairs({ "Z", "X", "C", "V" }) do
            local before = #T.forcedKeys()
            T.selectOnly(hero); T.key(1, key("hero.skill" .. i)); T.advance(0.2)
            T.eq(table.concat(T.forcedKeys(), "", before + 1), KEYS and letter or "", "skill " .. i)
        end
        for i = 1, 6 do
            used = nil
            T.selectOnly(hero); T.key(1, key("hero.item" .. i)); T.advance(0.5)
            T.eq(used, KEYS and UnitItemInSlot(hero, i - 1) or nil, "item " .. i)
        end
    end)

    T.kill(udg_base[4], T.unitsOf(1, T.footman())[1]); T.advance(8)
    T.check("when the game ends: the winners first", function() T.eq(FF_ES_page[0], 1, "page"); T.eq(T.result(1), nil, "still there") end)
    T.advance(6)
    T.check("and I leave after ten seconds, alone", function() T.eq(T.result(1), "victory", "mine"); T.eq(T.result(2), nil, "the teammate's") end)
end

local function watch()
    local lobby = T.defaultLobby()
    lobby[14] = { name = WINNER, observer = true }
    T.lobby(lobby, 14); T.boot(); T.advance(3)
    T.check("camera when I watch: automatic, with the saved zoom", function() T.eq(FF_oc_mode[13], 2, "camera"); T.eq(zoom_Get(), 2600, "zoom") end)
end

local STARTS = { choose = choose, play = play, watch = watch }
if again.words[1] then
    for i, name in ipairs(FILES) do local text = again.words[i + 1]; if text and text ~= "" then T.putFile(name, text) end end
    return STARTS[again.words[1]]()
end

--- Plays a start with the files, repeats its checks here and returns the files it leaves.
local function start(name, files)
    local checks, left = {}, {}
    for line in again.start(name, table.unpack(files)):lines() do
        local verdict, check = line:match("^(%u+) %S+ :: (.*)$")
        local file, text = line:match("^FILE (%S+) (.*)$")
        if verdict then checks[#checks + 1] = { name = check, failed = verdict ~= "PASS", lines = {} }
        elseif file then left[#left + 1] = text
        elseif #checks > 0 then table.insert(checks[#checks].lines, line) end
    end
    T.check(name .. ": the match was played", function() T.ok(#checks > 0, "checks") end)
    for _, check in ipairs(checks) do
        T.check(name .. ": " .. check.name, function() if check.failed then error(table.concat(check.lines, " "):sub(1, 400), 0) end end)
    end
    return left
end
local files = start("choose", {})
start("play", files)
start("watch", files)
