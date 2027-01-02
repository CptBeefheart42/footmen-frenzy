-- The Skins window (projects/799x/addons/52*-skins*.j) as the player at this computer uses it: skins for all heroes, skins
-- for one hero, who may wear what, trying on, hiding the others' skins, the table of heroes and debug mode.
local M = require("modes")
local OWNER, GUEST, WINNER = 1, 2, 4
local lobby = T.defaultLobby()
lobby[OWNER].name = "(EFL)RJE#11113"
lobby[WINNER].name = "grynox#11992" -- the list of owners says GrynoX
local switchedOff, setEnable = {}, BlzFrameSetEnable
function BlzFrameSetEnable(frame, on) switchedOff[frame] = switchedOff[frame] or not on; return setEnable(frame, on) end
M.boot(lobby)
T.check("the button in the top bar is on from the start: one that is switched on later can stay grey", function()
    T.ok(FF_TB_skinsButton.enabled ~= false, "on"); T.ok(not switchedOff[FF_TB_skinsButton], "never off")
end)
BlzFrameSetEnable = setEnable
T.sync(GUEST, "ffset", "skin.veil=2")
T.sync(WINNER, "ffset", "skin.veil=3")
T.key(OWNER, OSKEY_F8); T.advance(0.3)
T.check("before there is a hero, a locked skin says whom it is for, and there is nothing to try it on", function()
    for i = 0, FF_SR_TILES - 1 do
        local place = FF_SR_Place(1, i)
        if FF_SR_name[place].text:find("Laurel", 1, true) then T.clickFrame(OWNER, FF_SR_tile[place]) end
    end
    T.advance(0.5)
    T.ok(FF_SR_note.text:find("For: Season winner", 1, true), FF_SR_note.text); T.ok(not T.frameVisible(FF_SR_try), "no button")
end)
T.key(OWNER, OSKEY_F8)
M.startPub(false, "AR")
T.advance(3)

local VEIL, LAUREL, ROW = "ffholyveil", "fflaurel", 1
local function open() return T.frameVisible(FF_UI_window[FF_SW_window]) end
local function wears(unit, file) return #T.worn(unit, file) end
local function click(frame)
    T.ok(T.frameVisible(frame), "the player can see what they click")
    T.clickFrame(OWNER, frame); T.advance(0.5)
end
local function page(number) click(FF_UI_pageButton[number]) end
local function tiles()
    local found = {}
    for i = 0, FF_SR_TILES - 1 do
        local place = FF_SR_Place(ROW, i)
        if T.frameVisible(FF_SR_tile[place]) then
            local text = FF_SR_name[place].text
            found[#found + 1] = { frame = FF_SR_tile[place], name = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), text = text,
                                  dim = FF_SR_picture[place].alpha ~= 255 }
        end
    end
    return found
end
local function tile(name)
    for _, t in ipairs(tiles()) do if t.name == name then return t end end
    error("no skin " .. name)
end
local function names() local n = {} for i, t in ipairs(tiles()) do n[i] = t.name end return table.concat(n, ", ") end
local function used()
    local n = {}
    for _, t in ipairs(tiles()) do if t.text:sub(1, #FF_SR_GREEN) == FF_SR_GREEN then n[#n + 1] = t.name end end
    return table.concat(n, ", ")
end
--- The name of the skin an edge is drawn around, nil without one.
local function around(edge)
    for _, t in ipairs(tiles()) do if T.frameVisible(edge) and edge.at.other == t.frame then return t.name end end
end
local function has(text, part) T.ok(text:find(part, 1, true), text .. " says " .. part) end
local function hero(code) return FF_SK_HeroNamed(code) end
local function heroTile(code)
    local i = 0
    while FF_HT_HeroAt(i) ~= hero(code) do i = i + 1 end
    return FF_HT_tile[i], T.frameVisible(FF_HT_tick[i]), FF_HT_tip[i].text
end
local mine = udg_herO[OWNER]
local zeus, archmage = T.unit(OWNER, "H04T"), T.unit(OWNER, "H008")

T.check("a skin somebody wrote into their file without owning it stays off; an owner's is on from the start", function()
    T.eq(wears(udg_herO[GUEST], "war3mapImported\\ff"), 0, "the guest's hero")
    T.eq(wears(udg_herO[WINNER], LAUREL), 1, "the season winner's wreath")
end)

T.check("the button and F8 open and close the window; Settings takes its place", function()
    T.ok(not open(), "closed at the start")
    click(FF_TB_skinsButton); T.ok(open(), "the button opens it")
    T.key(OWNER, OSKEY_F8); T.ok(not open(), "F8 closes it")
    T.key(GUEST, OSKEY_F8); T.ok(not open(), "another player's F8 does nothing here")
    T.key(OWNER, OSKEY_F8); T.ok(open(), "F8 opens it")
    T.key(OWNER, OSKEY_F9)
    T.ok(not open() and T.frameVisible(FF_UI_window[FF_SM_window]), "F9 shows Settings instead")
    T.key(OWNER, OSKEY_F8); T.ok(open() and not T.frameVisible(FF_UI_window[FF_SM_window]), "and F8 the skins")
end)

T.check("General: the veils there are", function()
    T.eq(FF_SK_kinds, 1, "one row for one kind")
    T.eq(names(), "No veil, Halo, Holy Veil, Laurel Wreath", "all three veils")
    T.eq(used(), "No veil", "nothing chosen")
    T.ok(tile("Halo").dim and tile("Laurel Wreath").dim and not tile("Holy Veil").dim, "only the locked ones are dim")
    T.ok(not T.frameVisible(FF_SR_back[ROW]) and not T.frameVisible(FF_SR_next[ROW]), "no arrows")
    T.ok(not T.frameVisible(FF_SR_try), "nothing to try on")
    has(FF_SR_note.text, FF_SR_HINT)
end)

T.check("one click puts a skin on, with every hero, and saves it", function()
    click(tile("Holy Veil").frame)
    T.eq(used(), "Holy Veil", "in use"); T.eq(around(FF_SR_used[ROW]), "Holy Veil", "the edge of what is worn")
    for _, u in ipairs({ mine, zeus, archmage }) do T.eq(wears(u, VEIL), 1, T.str(u.typeId)) end
    T.advance(2)
    T.eq(T.saved("ff-settings.txt"), "FFS1;skin.veil=2", "the settings' file")
    T.eq(T.saved("ff-skins.txt"), nil, "no hero has its own skins")
end)

T.check("a locked skin says whom it is for and can be tried on: only the player sees it, for a while", function()
    click(tile("Halo").frame)
    T.eq(used(), "Holy Veil", "Halo stays off for the map team")
    has(FF_SR_note.text, "Halo"); has(FF_SR_note.text, "For: Champion rank 3")
    click(tile("Laurel Wreath").frame)
    T.eq(used(), "Holy Veil", "it is not put on")
    T.eq(around(FF_SR_edge), "Laurel Wreath", "the edge of what was clicked"); T.eq(around(FF_SR_used[ROW]), "Holy Veil", "the edge of what is worn")
    has(FF_SR_note.text, "Laurel Wreath"); has(FF_SR_note.text, "For: Season winner")
    click(FF_SR_try)
    T.eq(wears(zeus, LAUREL) * 10 + wears(zeus, VEIL), 10, "the wreath on the own screen")
    T.eq(FF_SK_Worn(OWNER, 0, FF_SK_VEILS), 2, "for the others it is the veil")
    has(FF_SR_note.text, "Only you see it")
    T.eq(FF_SR_try.text, "Take it off", "the button")
    click(FF_SR_try)
    T.eq(wears(zeus, LAUREL) * 10 + wears(zeus, VEIL), 1, "taken off")
    click(FF_SR_try)
    T.advance(FF_SK_TRY_TIME + 1)
    T.eq(wears(zeus, LAUREL) * 10 + wears(zeus, VEIL), 1, "it ends by itself")
    T.eq(FF_SR_try.text, "Try it on", "and the button says so")
    click(FF_SR_try); click(tile("No veil").frame)
    T.eq(wears(zeus), 0, "putting something on ends it, too")
    click(tile("Holy Veil").frame)
    T.ok(not T.frameVisible(FF_SR_try) and not around(FF_SR_edge), "nothing is picked any more")
end)

T.check("Custom heroes: every hero players can get, with a name under the mouse", function()
    page(FF_SW_heroes)
    T.ok(not T.frameVisible(FF_SR_box), "no rows of skins")
    local shown = 0
    for i = 0, FF_HT_COLUMNS * FF_HT_ROWS - 1 do if T.frameVisible(FF_HT_tile[i]) then shown = shown + 1 end end
    T.eq(shown, FF_SK_heroes, "heroes")
    T.ok(shown >= 86, "all of them: " .. shown)
    T.eq(hero("H00K") + hero("H043"), 0, "none that is switched off")
    local _, tick, tip = heroTile("H04T")
    T.ok(not tick, "no tick")
    has(tip, GetObjectName(T.id("H04T"))); has(tip, "wears the general skins")
    T.eq(FF_HT_mine.text, "My hero", "the button")
    T.eq(FF_HT_bar, nil, "no scroll bar while all fit")
end)

T.check("a hero starts with the general skins; its first change gives it its own, and the general ones stop counting", function()
    click((heroTile("H04T")))
    T.eq(FF_SW_name.text, GetObjectName(T.id("H04T")), "the open hero")
    T.eq(used(), "Holy Veil", "the general veil")
    T.ok(not T.frameVisible(FF_SW_reset), "nothing to reset")
    click(tile("No veil").frame)
    T.eq(used(), "No veil", "its own")
    T.eq(wears(zeus), 0, "Zeus"); T.eq(wears(archmage, VEIL), 1, "the others keep theirs")
    has(FF_SW_about.text, "own skins")
    T.advance(2)
    T.eq(T.saved("ff-skins.txt"), "FFK1;H04T=0", "the file")
    click(FF_SW_back)
    local _, tick, tip = heroTile("H04T")
    T.ok(tick, "a tick"); has(tip, "has its own skins")
    has(FF_SW_count.text, "1")
    click((heroTile("H04T"))); click(tile("Holy Veil").frame)
    page(FF_SW_general); click(tile("No veil").frame)
    T.eq(wears(zeus, VEIL), 1, "the general skins do not count for Zeus")
    T.eq(wears(archmage) + wears(mine), 0, "but for everybody else")
end)

T.check("Reset this hero brings the general skins back", function()
    page(FF_SW_heroes); click((heroTile("H04T"))); click(FF_SW_reset)
    T.eq(used(), "No veil", "the general choice")
    T.eq(wears(zeus), 0, "Zeus")
    T.ok(not T.frameVisible(FF_SW_reset), "nothing more to reset")
    T.advance(2)
    T.eq(T.saved("ff-skins.txt"), "FFK1", "the file")
    page(FF_SW_heroes)
    T.ok(not select(2, heroTile("H04T")), "no tick")
    T.eq(FF_SW_count.text, "", "no count")
end)

T.check("the hero the player has is one click away", function()
    click(FF_HT_mine)
    T.eq(FF_SW_name.text, GetObjectName(mine.typeId), "opened")
    click(tile("Holy Veil").frame)
    T.eq(wears(mine, VEIL), 1, "dressed"); T.eq(wears(archmage), 0, "alone")
    T.key(OWNER, OSKEY_F8); T.key(OWNER, OSKEY_F8)
    page(FF_SW_heroes)
    T.ok(T.frameVisible(FF_HT_page) and not T.frameVisible(FF_SW_head), "the page opens with the table again")
end)

T.check("what another player tries on can't be seen, and their hero has the same things on it", function()
    T.sync(GUEST, "fftry", "4"); T.advance(0.5)
    local worn = T.worn(udg_herO[GUEST])
    T.eq(#worn, 1, "one thing on the hero")
    T.eq(worn[1].path, "", "that shows nothing here")
    for _, nonsense in ipairs({ "0", "99", "-1" }) do T.sync(GUEST, "fftry", nonsense) end
    T.advance(0.5)
    T.eq(wears(udg_herO[GUEST]), 0, "gone; nonsense changes nothing")
end)

T.check("another player's own sets count for their heroes alone, and only with skins they own", function()
    local theirs = T.unit(WINNER, "H04T")
    T.sync(WINNER, "ffskin", "H04T=1;XXXX=3;H008=7x;=3;;H009"); T.sync(GUEST, "ffskin", "H04T=2"); T.advance(0.5)
    T.eq(wears(theirs, "ffhaloring") * 10 + wears(udg_herO[WINNER], LAUREL), 11, "the champion's Zeus wears the Halo, their hero the wreath")
    T.sync(WINNER, "ffskin", "H04T=0"); T.advance(0.5)
    T.eq(wears(theirs) * 10 + wears(udg_herO[WINNER], LAUREL), 1, "the winner's Zeus has none, their hero the wreath")
    T.eq(FF_SK_ownSets[WINNER], 1, "nonsense is no set")
    T.eq(wears(T.unit(GUEST, "H04T")), 0, "the guest's stays bare")
    T.sync(WINNER, "ffskin", "H04T="); T.advance(0.5)
    T.eq(wears(theirs, LAUREL), 1, "the wreath is back")
end)

T.check("the check box hides the others' skins, not the own", function()
    click(FF_SC_control[FF_SO_SKIN_OTHERS])
    T.eq(wears(udg_herO[WINNER], LAUREL), 0, "the winner's wreath is hidden")
    T.ok(wears(udg_herO[WINNER]) > 0, "so the game stays in step")
    T.eq(wears(mine, VEIL), 1, "the own veil stays")
    click(FF_SC_control[FF_SO_SKIN_OTHERS])
    T.eq(wears(udg_herO[WINNER], LAUREL), 1, "back")
end)

T.check("Reset to default in the Settings window leaves the skins alone", function()
    page(FF_SW_general); click(tile("Holy Veil").frame)
    T.key(OWNER, OSKEY_F9); click(FF_SM_reset); T.advance(2)
    T.eq(wears(mine, VEIL) + wears(archmage, VEIL), 2, "still on")
    T.eq(T.saved("ff-settings.txt"), "FFS1;skin.veil=2", "still saved")
    T.key(OWNER, OSKEY_F8)
end)

T.check("more skins than places: the arrows turn the row", function()
    for n = 10, 13 do FF_SK_Skin(FF_SK_VEILS, n, "Veil " .. n, "x.blp", 0) end
    FF_SW_Show()
    T.eq(names(), "No veil, Halo, Holy Veil, Laurel Wreath, Veil 10", "the first five")
    T.ok(not T.frameVisible(FF_SR_back[ROW]), "nothing before them")
    click(FF_SR_next[ROW])
    T.eq(names(), "Veil 11, Veil 12, Veil 13", "the rest")
    T.ok(not T.frameVisible(FF_SR_next[ROW]), "nothing after them")
    click(FF_SR_back[ROW])
    T.eq(#tiles(), 5, "back")
    FF_SK_count = FF_SK_count - 4
    FF_SW_Show()
end)

-- the vote for debug mode (-debug) is open only at the start of a game
FF_DBG_on = true; T.advance(0.5)
T.check("in debug mode everybody may wear everything of the shop, and nothing of it is saved", function()
    T.eq(wears(udg_herO[GUEST], VEIL), 1, "the guest's own choice counts now")
    T.ok(not tile("Halo").dim and not tile("Laurel Wreath").dim, "no lock")
    T.eq(names(), "No veil, Halo, Holy Veil, Laurel Wreath", "every veil of the shop")
    click(tile("Laurel Wreath").frame)
    T.eq(wears(archmage, LAUREL), 1, "the wreath")
    page(FF_SW_heroes); click((heroTile("H04T"))); click(tile("Holy Veil").frame)
    T.eq(wears(zeus, VEIL), 1, "one hero's own")
    T.advance(2)
    T.eq(T.saved("ff-settings.txt"), "FFS1;skin.veil=2", "the settings' file keeps the own choice")
    T.eq(T.saved("ff-skins.txt"), "FFK1;" .. T.str(mine.typeId) .. "=2", "so does the heroes'")
end)
