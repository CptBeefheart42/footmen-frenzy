-- The Settings window (F9) as the player at this computer uses it: opening, closing, pages, every control, keys.
local lobby = T.defaultLobby()
T.lobby(lobby, 1)
T.boot()
T.advance(3)

local function window() return FF_UI_window[FF_SM_window] end
local function open() return T.frameVisible(window()) end
local function page(label)
    for i = 1, FF_UI_pages do
        if FF_UI_pageLabel[i] == label then return FF_UI_pageButton[i], FF_UI_pageFrame[i] end
    end
    error("no page " .. label)
end
local function goTo(label) local button = page(label); T.clickFrame(1, button); T.advance(0) end
local function control(name) return FF_SC_control[FF_SO_Find(name)] end
local function mine(name) return FF_SO_mine[FF_SO_Find(name)] end
local ALL = { "Game", "Hotkeys", "End screen", "Library", "Commands", "What's new", "Credits" }
local LATER = { Library = true }
local HIDDEN = { Hotkeys = not FF_CFG_MENU_PAGES_HOTKEYS }

T.check("the window is closed at the start", function() T.ok(not open(), "closed") end)
T.clickFrame(1, FF_TB_settingsButton)
T.check("the button in the top bar opens it", function() T.ok(open(), "open") end)
T.clickFrame(1, FF_TB_settingsButton)
T.check("and closes it", function() T.ok(not open(), "closed") end)
T.key(1, OSKEY_F9)
T.check("F9 opens it", function() T.ok(open(), "open") end)
T.key(1, OSKEY_ESCAPE)
T.check("Esc closes it", function() T.ok(not open(), "closed") end)
T.advance(1)
T.key(2, OSKEY_F9)
T.clickFrame(2, FF_TB_settingsButton)
T.check("another player's F9 and click do nothing here", function() T.ok(not open(), "closed") end)
T.key(1, OSKEY_F9)

T.check("every page opens alone; one that is not ready does not", function()
    for _, label in ipairs(ALL) do
        local button = page(label)
        if HIDDEN[label] then
            T.ok(not T.frameVisible(button), label .. " is hidden")
        else
            T.eq(button.enabled, not LATER[label], label .. " can be clicked")
            T.eq(button.text:find("(later)", 1, true) ~= nil, LATER[label] == true, label .. " says that it comes later")
            if button.enabled then
                goTo(label)
                for _, other in ipairs(ALL) do
                    local _, frame = page(other)
                    T.eq(T.frameVisible(frame), other == label, other .. " while " .. label .. " is open")
                end
            end
        end
    end
end)

goTo("Game")
T.check("the page shows the standard values", function()
    T.eq(control("pool.keep").text, "0", "gold I keep")
    T.eq(control("vote.heroes").text, "Ask me", "vote on heroes")
    T.ok(not FF_SC_mark[FF_SO_Find("pool.menu")].visible, "the box is empty")
    T.eq(FF_GP_zoom.value, zoom_Get(), "zoom")
end)
local function choose(name, label)
    T.clickFrame(1, control(name))
    for i = 0, FF_SC_ENTRIES - 1 do
        local entry = FF_SC_entry[i]
        if T.frameVisible(entry) and entry.text == label then T.clickFrame(1, entry) return end
    end
    error("no entry " .. label .. " under " .. name)
end
T.clickFrame(1, control("pool.keep"))
T.check("a drop-down opens its list, and a second click closes it", function()
    T.ok(T.frameVisible(FF_SC_panel), "open")
    T.clickFrame(1, control("pool.keep"))
    T.ok(not T.frameVisible(FF_SC_panel), "closed")
end)
choose("pool.keep", "150")
T.clickFrame(1, control("pool.menu"))
choose("vote.pool", "Allow Pooling")
choose("vote.heroes", "All Random")
choose("camera.observer", "Automatic")
T.slide(FF_GP_zoom, 3000)
T.advance(2)
T.check("every control changes its option", function()
    for name, value in pairs({ ["pool.keep"] = "150", ["pool.menu"] = "on", ["vote.pool"] = "allow", ["vote.heroes"] = "ar",
                               ["camera.observer"] = "auto" }) do T.eq(mine(name), value, name) end
    T.eq(T.saved("ff-settings.txt"), "FFS1;camera.observer=auto;pool.keep=150;pool.menu=on;vote.pool=allow;vote.heroes=ar", "the file")
    T.eq(control("vote.heroes").text, "All Random", "what the drop-down says")
    T.ok(FF_SC_mark[FF_SO_Find("pool.menu")].visible, "the check mark")
    T.ok(not T.frameVisible(FF_SC_panel), "the list is closed")
    T.eq(zoom_Get(), 3000, "zoom")
    T.eq(zoom__slider.value, 3000, "the slider beside the minimap follows")
end)
T.chat(1, "-zoom 2200")
T.advance(2)
T.check("the window follows a zoom from outside", function() T.eq(FF_GP_zoom.value, 2200, "zoom") end)

T.clickFrame(1, FF_SM_reset)
T.advance(2)
T.check("reset gives the page's standard values back, and the zoom", function()
    T.eq(T.saved("ff-settings.txt"), "FFS1", "the file")
    T.eq(control("pool.keep").text, "0", "gold I keep")
    T.ok(not FF_SC_mark[FF_SO_Find("pool.menu")].visible, "the box is empty")
    T.eq(zoom_Get(), 1650, "zoom")
end)

goTo("What's new")
T.check("both lists of news can be read to the end", function()
    local first, second = FF_IP_box[FF_IP_newsBox[1]], FF_IP_box[FF_IP_newsBox[2]]
    T.ok(T.frameVisible(first) and not T.frameVisible(second), "the newest version first")
    T.clickFrame(1, FF_IP_newsButton[2])
    T.ok(T.frameVisible(second) and not T.frameVisible(first), "then everything since the last stable version")
    T.ok(#second.text > #first.text, "the longer list")
    T.ok(second.text:find("Soldier's Mask", 1, true), "its last parts are there")
end)
T.check("commands and credits hold their real text, from the first line", function()
    for label, words in pairs({ Commands = { "F8", "-draft", "-forfeit" }, Credits = { "tiny.cc/footmen", "Authors:", "Thrall - Murlocologist" } }) do
        goTo(label); T.advance(1)
        local box
        for i = 1, FF_IP_boxes do if T.frameVisible(FF_IP_box[i]) then box = i end end
        for _, word in ipairs(words) do T.ok(FF_IP_box[box].text:find(word, 1, true), label .. ": " .. word) end
        T.eq(FF_IP_bar[box].value, FF_IP_FIRST_LINE, label .. " at its first line")
    end
end)
T.check("each list opens at its first line", function()
    for list = 1, 2 do
        goTo("Game"); goTo("What's new")
        T.clickFrame(1, FF_IP_newsButton[list]); T.advance(1)
        T.eq(FF_IP_bar[FF_IP_newsBox[list]].value, FF_IP_FIRST_LINE, "list " .. list)
    end
end)
T.key(1, OSKEY_ESCAPE)

T.key(1, OSKEY_ESCAPE); T.advance(1)
SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 1000.0, 0.0)
zoom__chosen = 0
local saved = T.saved("ff-config.txt")
T.key(1, OSKEY_F9); goTo("Game"); T.advance(3)
T.check("opening the window leaves a camera outside the slider's range alone", function()
    T.eq(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE), 1000.0, "the camera")
    T.eq(zoom__chosen, 0, "no zoom was chosen"); T.eq(T.saved("ff-config.txt"), saved, "nothing was saved")
end)
