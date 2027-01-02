// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): a window in the look of the game's own menus, with pages.
//
// FF_UI_Window makes one, FF_UI_Page adds a page with its button at the left; the page's builder puts its parts into
// the frame it gets back. Positions and sizes are pixels of a 1920x1080 screen, counted from the parent's top left.
//
// Every frame is made for every player, hidden (a frame made for one player only desyncs the game). Opening, closing
// and turning pages happens on the player's own screen, so the state below differs from computer to computer.

globals
    constant real FF_UI_PX = 0.000555556
    constant integer FF_UI_LEFT = 54
    constant integer FF_UI_TOP = 122
    constant integer FF_UI_WIDTH = 1110
    constant integer FF_UI_HEIGHT = 666
    constant integer FF_UI_PAGE_LEFT = 274
    constant integer FF_UI_PAGE_TOP = 94
    constant integer FF_UI_PAGE_WIDTH = 794
    constant integer FF_UI_PAGE_HEIGHT = 470
    constant string FF_UI_GOLD = "|cfffcd312"
    constant string FF_UI_GREY = "|cffcdd4ce"
    // windows
    integer FF_UI_windows = 0
    framehandle array FF_UI_window
    framehandle array FF_UI_close
    integer array FF_UI_navY
    // pages, numbered over all windows
    integer FF_UI_pages = 0
    integer array FF_UI_pageWindow
    // the short name the counting uses (51n-settings-usage.j), which outlives other words on the button
    string array FF_UI_pageKey
    string array FF_UI_pageLabel
    framehandle array FF_UI_pageButton
    framehandle array FF_UI_pageFrame
    trigger FF_UI_clicks = null
    // runs after a window opened or closed or a page turned, on that player's computer
    trigger FF_UI_turned = null
    // on this player's screen: the open window (0: none), and the page each window shows
    integer FF_UI_shown = 0
    integer array FF_UI_page
endglobals

// Puts a frame at x, y inside `parent`, w wide and h high.
function FF_UI_Put takes framehandle f, framehandle parent, integer x, integer y, integer w, integer h returns nothing
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, parent, FRAMEPOINT_TOPLEFT, x * FF_UI_PX, -y * FF_UI_PX)
    call BlzFrameSetSize(f, w * FF_UI_PX, h * FF_UI_PX)
endfunction

// A text from a template of FFSettings.fdf (FFTitle, FFHead, FFText); the mouse goes through it.
function FF_UI_Text takes string template, framehandle parent, string text, integer x, integer y, integer w, integer h returns framehandle
    local framehandle f = BlzCreateFrame(template, parent, 0, 0)
    call FF_UI_Put(f, parent, x, y, w, h)
    call BlzFrameSetText(f, text)
    call BlzFrameSetEnable(f, false)
    return f
endfunction

// A button that reports its clicks to trigger `clicks`.
function FF_UI_Button takes string template, framehandle parent, string text, integer x, integer y, integer w, integer h, trigger clicks returns framehandle
    local framehandle f = BlzCreateFrame(template, parent, 0, 0)
    call FF_UI_Put(f, parent, x, y, w, h)
    call BlzFrameSetText(f, text)
    call BlzTriggerRegisterFrameEvent(clicks, f, FRAMEEVENT_CONTROL_CLICK)
    return f
endfunction

// A clicked button keeps the keyboard, and the game's hotkeys stop; switching it off and on gives the keyboard back.
function FF_UI_Release takes framehandle f returns nothing
    if BlzFrameGetEnable(f) then
        call BlzFrameSetEnable(f, false)
        call BlzFrameSetEnable(f, true)
    endif
endfunction

// Shows page `page` of its window on this player's screen.
function FF_UI_Turn takes integer page returns nothing
    local integer window = FF_UI_pageWindow[page]
    local integer i = 1
    set FF_UI_page[window] = page
    loop
        exitwhen i > FF_UI_pages
        if FF_UI_pageWindow[i] == window and BlzFrameGetEnable(FF_UI_pageButton[i]) then
            call BlzFrameSetVisible(FF_UI_pageFrame[i], i == page)
            if i == page then
                call BlzFrameSetText(FF_UI_pageButton[i], FF_UI_GOLD + FF_UI_pageLabel[i] + "|r")
            else
                call BlzFrameSetText(FF_UI_pageButton[i], FF_UI_pageLabel[i])
            endif
        endif
        set i = i + 1
    endloop
    call TriggerExecute(FF_UI_turned)
endfunction

// Shows window `window` on this player's screen and hides any other; 0 hides them all.
function FF_UI_Show takes integer window returns nothing
    local integer i = 1
    set FF_UI_shown = window
    loop
        exitwhen i > FF_UI_windows
        call BlzFrameSetVisible(FF_UI_window[i], i == window)
        set i = i + 1
    endloop
    if window > 0 then
        call FF_UI_Turn(FF_UI_page[window])
    else
        call TriggerExecute(FF_UI_turned)
    endif
endfunction

// Opens window `window` on this player's screen, or closes it when it is open.
function FF_UI_Toggle takes integer window returns nothing
    if FF_UI_shown == window then
        call FF_UI_Show(0)
    else
        call FF_UI_Show(window)
    endif
endfunction

function FF_UI_OnClick takes nothing returns nothing
    local framehandle f = BlzGetTriggerFrame()
    local integer i = 1
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_UI_Release(f)
        loop
            exitwhen i > FF_UI_windows
            if f == FF_UI_close[i] then
                call FF_UI_Show(0)
            endif
            set i = i + 1
        endloop
        set i = 1
        loop
            exitwhen i > FF_UI_pages
            if f == FF_UI_pageButton[i] then
                call FF_UI_Turn(i)
            endif
            set i = i + 1
        endloop
    endif
    set f = null
endfunction

// A new window, hidden; returns its number. `note` is a short line at the top right.
function FF_UI_Window takes string title, string note returns integer
    local integer window = FF_UI_windows + 1
    local framehandle f = BlzCreateFrame("EscMenuBackdrop", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0, 0)
    set FF_UI_windows = window
    set FF_UI_window[window] = f
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, FF_UI_LEFT * FF_UI_PX, 0.6 - FF_UI_TOP * FF_UI_PX)
    call BlzFrameSetSize(f, FF_UI_WIDTH * FF_UI_PX, FF_UI_HEIGHT * FF_UI_PX)
    call BlzFrameSetLevel(f, 30)
    call FF_UI_Text("FFTitle", f, title, 42, 40, 500, 44)
    call FF_UI_Text("FFNote", f, note, 568, 40, 500, 44)
    set FF_UI_close[window] = FF_UI_Button("FFButton", f, "Close", 908, 584, 160, 44, FF_UI_clicks)
    set FF_UI_navY[window] = 94
    call BlzFrameSetVisible(f, false)
    set f = null
    return window
endfunction

// A small heading above the next pages of the list at the left.
function FF_UI_NavHead takes integer window, string text returns nothing
    call FF_UI_Text("FFText", FF_UI_window[window], FF_UI_GREY + text + "|r", 46, FF_UI_navY[window], 196, 24)
    set FF_UI_navY[window] = FF_UI_navY[window] + 26
endfunction

// A page of window `window`, with its button below the last one; returns its number. The page's parts go into
// FF_UI_pageFrame. A page that is not ready has a grey button and can't be opened.
function FF_UI_Page takes integer window, string name, string label, boolean ready returns integer
    local integer page = FF_UI_pages + 1
    local framehandle f
    set FF_UI_pages = page
    set FF_UI_pageWindow[page] = window
    set FF_UI_pageKey[page] = name
    set FF_UI_pageLabel[page] = label
    if not ready then
        set label = label + " (later)"
    endif
    set FF_UI_pageButton[page] = FF_UI_Button("FFPageButton", FF_UI_window[window], label, 42, FF_UI_navY[window], 200, 40, FF_UI_clicks)
    call BlzFrameSetEnable(FF_UI_pageButton[page], ready)
    set FF_UI_navY[window] = FF_UI_navY[window] + 42
    set f = BlzCreateFrameByType("FRAME", "FFPage", FF_UI_window[window], "", 0)
    call FF_UI_Put(f, FF_UI_window[window], FF_UI_PAGE_LEFT, FF_UI_PAGE_TOP, FF_UI_PAGE_WIDTH, FF_UI_PAGE_HEIGHT)
    call BlzFrameSetVisible(f, false)
    set FF_UI_pageFrame[page] = f
    if ready and FF_UI_page[window] == 0 then
        set FF_UI_page[window] = page
    endif
    set f = null
    return page
endfunction

// Loads the templates; before the first window.
function FF_UI_Init takes nothing returns nothing
    call BlzLoadTOCFile("war3mapImported\\FFSettings.toc")
    set FF_UI_clicks = CreateTrigger()
    call TriggerAddAction(FF_UI_clicks, function FF_UI_OnClick)
    set FF_UI_turned = CreateTrigger()
endfunction
