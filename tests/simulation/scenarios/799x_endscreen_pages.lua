-- What is on the screen on every page of the end screen, and that all of it goes when a made-up one is closed.
T.lobby({ [1] = { name = "Tester#30001" }, [4] = { name = "Rival#30002" } })
T.boot(); T.advance(30)
T.chat(1, "-debug"); T.advance(40)
T.pickHeroes(); T.advance(5)
T.chat(1, "-endscreen 1"); T.advance(10)

local function seen(frame) return frame ~= nil and T.frameVisible(frame) end
local function count(frames, n) local on = 0; for i = 0, n do if seen(frames[i]) then on = on + 1 end end; return on end

--- How often each text stands on the screen, without its colour.
local function texts()
    local found = {}
    for _, f in ipairs(T.frames()) do
        if (f.text or "") ~= "" and seen(f) then
            local text = f.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            found[text] = (found[text] or 0) + 1
        end
    end
    return found
end
local YOU = { [FF_EP_TEAMS] = { "You", "Team 1, yours" }, [FF_EP_STATS] = { "Tester  You" } }
local HEADS = {
    [FF_EP_TEAMS] = { "Units killed", "Heroes killed", "Buildings razed", "Hill gold", "Upgrade gold" },
    [FF_EP_STATS] = { "Player", "Medals", "killed", "lost", "razed", "base tier", "allies", "gold", "mutes", "denied", "Best of all 12" },
}
local function marked(all, mark) local n = 0; for text, times in pairs(all) do if text:find(mark, 1, true) then n = n + times end end; return n end

local clickable = {}
for page = FF_EP_WINNERS, FF_EP_AWARDS do
    if page > FF_EP_WINNERS then T.clickFrame(1, FF_EP_tab[page]); T.advance(0.2) end
    T.check(FF_EP_title[page] .. ": only this page, with its arrows and bars", function()
        for other = FF_EP_WINNERS, FF_EP_AWARDS do T.eq(seen(FF_EP_page[other]), other == page, "page " .. other) end
        T.eq(seen(FF_EP_back), page > FF_EP_WINNERS, "the arrow back")
        T.eq(seen(FF_EP_next), page < FF_EP_AWARDS, "the arrow on")
        T.ok(seen(FF_EP_leave) and seen(FF_EP_resume), "End game and the way back")
        T.ok(not seen(FF_EP_before) and not seen(FF_EP_after), "only watchers go through the players")
        T.eq(seen(FF_EP_rowButton[0]), page == FF_EP_STATS, "the rows of the table")
    end)
    clickable[page] = count(FF_EP_button, FF_EP_buttons - 1)
    if HEADS[page] then T.check(FF_EP_title[page] .. ": the headings, and the player's own line marked once", function()
        local all = texts()
        for _, head in ipairs(HEADS[page]) do T.ok(all[head], head) end
        for _, you in ipairs(YOU[page]) do T.eq(all[you], 1, you) end
        T.eq(marked(all, "You") + marked(all, "yours"), #YOU[page], "nobody else's")
    end) end
end
T.check("the places to click belong to their page", function()
    T.eq(clickable[FF_EP_AWARDS], clickable[FF_EP_WINNERS], "the first and the last page have only the strip")
    T.ok(clickable[FF_EP_MATCH] > clickable[FF_EP_WINNERS], "the spots of the picture")
    T.ok(clickable[FF_EP_STATS] > clickable[FF_EP_WINNERS], "the rows of the table")
end)

local buttons = {}
for i = 0, FF_EP_buttons - 1 do buttons[i] = FF_EP_button[i] end
T.clickFrame(1, FF_EP_resume); T.advance(5)
T.check("back in the game nothing of it is left, and nothing invisible catches the mouse", function()
    T.ok(not FF_ES_on, "the end screen is closed")
    T.ok(not seen(FF_EP_root), "the pages")
    T.eq(count(buttons, #buttons), 0, "places to click")
end)
