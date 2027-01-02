-- What is on the screen on every page of the end screen, and that all of it goes when a made-up one is closed.
T.lobby({ [1] = { name = "Tester#30001" }, [4] = { name = "Rival#30002" } })
T.boot(); T.advance(30)
T.chat(1, "-debug"); T.advance(40)
T.pickHeroes(); T.advance(5)
T.chat(1, "-endscreen 1"); T.advance(10)

local function seen(frame) return frame ~= nil and T.frameVisible(frame) end
local function count(frames, n) local on = 0; for i = 0, n do if seen(frames[i]) then on = on + 1 end end; return on end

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
