-- The table of heroes in the Skins window with more heroes than it shows: it scrolls by its bar and by the mouse wheel.
local M = require("modes")
T.lobby(T.defaultLobby(), 1)
T.boot()
-- as if the roster had grown; the window is made a moment after the start
for n = 1, 30 do
    local code = ("H8%02d"):format(n)
    FF_SK_AddHero(T.id(code))
    FF_SF_now[FF_SK_heroes], FF_SF_kept[FF_SK_heroes] = "", ""
end
T.advance(3)
T.key(1, OSKEY_F8); T.clickFrame(1, FF_UI_pageButton[FF_SW_heroes]); T.advance(0.5)
local LAST = FF_HT_COLUMNS * FF_HT_ROWS - 1
local function first() return FF_SK_heroCode[FF_HT_HeroAt(0)] end
local function lastShown()
    for i = LAST, 0, -1 do if T.frameVisible(FF_HT_tile[i]) then return FF_SK_heroCode[FF_HT_HeroAt(i)] end end
end

T.check("every hero is there once, by the letters of the name", function()
    local seen, before = {}, ""
    for place = 1, FF_SK_heroes do
        local hero = FF_HT_order[place]
        local name = GetObjectName(FF_SK_heroType[hero]):upper():gsub("%A", ""):sub(1, 12)
        T.ok(before <= name, before .. " before " .. name); T.ok(not seen[hero], "once")
        seen[hero], before = true, name
    end
    T.eq(GetObjectName(FF_SK_heroType[FF_HT_order[1]]), "AKAMA", "the first hero")
end)
T.check("the first rows are shown, with a scroll bar", function()
    T.eq(first(), FF_SK_heroCode[FF_HT_order[1]], "the first hero")
    T.ok(T.frameVisible(FF_HT_bar), "the bar")
    T.eq(FF_HT_bar.value, FF_HT_bar.high, "at its top")
    T.ok(FF_SK_heroes > LAST + 1, "more heroes than tiles: " .. FF_SK_heroes)
end)

T.check("the wheel moves a row at a time and stops at both ends", function()
    T.wheel(FF_HT_tile[0], 1); T.advance(0.1)
    T.eq(FF_HT_skip, 0, "nothing above")
    T.wheel(FF_HT_tile[20], -1); T.advance(0.1)
    T.eq(first(), FF_SK_heroCode[FF_HT_order[FF_HT_COLUMNS + 1]], "one row down")
    T.eq(FF_HT_bar.value, FF_HT_bar.high - 1, "the bar follows")
    for _ = 1, 9 do T.wheel(FF_HT_bar, -1); T.advance(0.1) end
    T.eq(FF_HT_skip, FF_HT_Most(), "the end")
    T.eq(lastShown(), FF_SK_heroCode[FF_HT_order[FF_SK_heroes]], "the last hero is in view")
end)

T.check("the bar moves the table, and a click opens the hero that is shown", function()
    T.slide(FF_HT_bar, FF_HT_bar.high); T.advance(0.1)
    T.eq(FF_HT_skip, 0, "back at the top")
    T.wheel(FF_HT_bar, -1); T.wheel(FF_HT_bar, -1)
    T.slideNews(FF_HT_bar, FF_HT_bar.high - 1); T.advance(0.1)
    T.eq(FF_HT_skip, 2, "the late news of the first turn does not undo the second")
    T.slide(FF_HT_bar, FF_HT_bar.high - 1); T.advance(0.1)
    local code = FF_SK_heroCode[FF_HT_HeroAt(3)]
    T.clickFrame(1, FF_HT_tile[3]); T.advance(0.5)
    T.eq(FF_SK_heroCode[FF_SW_hero], code, "the open hero")
    T.clickFrame(1, FF_SW_back); T.advance(0.5)
    T.eq(FF_HT_skip, 1, "Back shows the same place of the table")
end)
