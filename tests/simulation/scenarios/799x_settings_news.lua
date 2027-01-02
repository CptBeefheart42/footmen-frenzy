-- The page "What's new" with the two lists of a release that follows a candidate: the newest version's own changes, then
-- everything since the last stable version. The release notes of the day may have one list (799x_settings_window).
FF_NEWS_LISTS, FF_NEWS_LINES = 2, 3
function FF_NEWS_Init()
    FF_NEWS_title[1], FF_NEWS_from[1] = "New in 9.0.0", "9.0.0-rc1"
    FF_NEWS_title[2], FF_NEWS_from[2] = "All since 8.0.0", "8.0.0"
    FF_NEWS_list[1], FF_NEWS_line[1] = 1, "- a fix"
    FF_NEWS_list[2], FF_NEWS_line[2] = 2, "- a hero"
    FF_NEWS_list[3], FF_NEWS_line[3] = 2, "- the last line"
end
local M = require("modes")
M.boot()
local function goTo(label) for i, button in pairs(FF_UI_pageButton) do if FF_UI_pageLabel[i] == label then T.clickFrame(1, button) end end end
local box = { FF_IP_box[FF_IP_newsBox[1]], FF_IP_box[FF_IP_newsBox[2]] }
T.key(1, OSKEY_F9); T.advance(0.2)

T.check("each list has its button and its text", function()
    goTo("What's new")
    T.ok(T.frameVisible(box[1]) and not T.frameVisible(box[2]), "the newest version first")
    T.eq(FF_IP_newsFrom.text, "Changes since 9.0.0-rc1", "what it compares with")
    T.clickFrame(1, FF_IP_newsButton[2])
    T.ok(T.frameVisible(box[2]) and not T.frameVisible(box[1]), "then everything since the last stable version")
    T.eq(FF_IP_newsFrom.text, "Changes since 8.0.0", "what that compares with")
    T.ok(box[2].text:find("- a hero", 1, true) and box[2].text:find("- the last line", 1, true), "all its lines")
    T.eq(box[1].text:find("- a hero", 1, true), nil, "the other list has its own only")
end)
T.check("each list opens at its first line", function()
    for list = 1, 2 do
        goTo("Game"); goTo("What's new")
        T.clickFrame(1, FF_IP_newsButton[list]); T.advance(1)
        T.eq(FF_IP_bar[FF_IP_newsBox[list]].value, FF_IP_FIRST_LINE, "list " .. list)
    end
end)
