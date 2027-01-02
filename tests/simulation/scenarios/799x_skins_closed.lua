-- The Skins window of a player who owns nothing: what they can earn is there, locked; a veil only the map's makers wear is
-- not, by no way, until debug mode opens everything.
local M = require("modes")
local MAKER, MAKERS_VEIL = 2, "Holy Veil"
local lobby = T.defaultLobby()
lobby[1].name, lobby[MAKER].name = "Newcomer#1234", "(EFL)RJE#11113"
T.putFile("ff-settings.txt", "FFS1;skin.veil=2")   -- written into the file by hand
M.boot(lobby)
M.startPub(false, "AR")
T.sync(MAKER, "ffset", "skin.veil=2")
T.advance(3)

local function row()
    local names, locked = {}, {}
    for i = 0, FF_SR_TILES - 1 do
        local place = FF_SR_Place(1, i)
        if T.frameVisible(FF_SR_tile[place]) then
            names[#names + 1] = FF_SR_name[place].text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            if FF_SR_picture[place].alpha ~= 255 then locked[#locked + 1] = names[#names] end
        end
    end
    return table.concat(names, ", "), table.concat(locked, ", ")
end
--- Whether a text or a picture of the maker's veil is anywhere on the screen.
local function onScreen()
    for _, f in ipairs(T.frames()) do
        if T.frameVisible(f) and ((f.text or ""):find(MAKERS_VEIL, 1, true) or (f.text or ""):find("Map team", 1, true)) then return f.text end
    end
end

T.key(1, OSKEY_F8); T.advance(0.5)
T.check("the shop shows the veils a player can earn, locked, and not the makers' one", function()
    local names, locked = row()
    T.eq(names, "No veil, Halo, Laurel Wreath", "the row"); T.eq(locked, "Halo, Laurel Wreath", "the locked ones")
    local pages = 0
    for page = 1, FF_UI_pages do
        if T.frameVisible(FF_UI_pageButton[page]) then
            T.clickFrame(1, FF_UI_pageButton[page]); T.advance(0.5)
            T.eq(onScreen(), nil, "a word about it on page " .. page); pages = pages + 1
        end
    end
    T.eq(pages, 3, "the window's pages")
end)
T.check("a player who writes it into their file does not wear it, nor can they ask for it", function()
    T.eq(#T.worn(udg_herO[1], "ffholyveil"), 0, "from the file")
    T.sync(1, "fftry", tostring(FF_SK_Find(FF_SK_VEILS, 2))); T.advance(0.5)
    T.eq(#T.worn(udg_herO[1], "ffholyveil"), 0, "tried on")
end)
T.check("everybody sees it on the hero of its maker", function() T.eq(#T.worn(udg_herO[MAKER], "ffholyveil"), 1, "the maker's hero") end)

FF_DBG_on = true; T.advance(0.5)
T.clickFrame(1, FF_UI_pageButton[FF_SW_general]); T.advance(0.5)
T.check("debug mode opens every veil", function()
    local names, locked = row()
    T.eq(names, "No veil, Halo, Holy Veil, Laurel Wreath", "the row"); T.eq(locked, "", "no lock")
end)
