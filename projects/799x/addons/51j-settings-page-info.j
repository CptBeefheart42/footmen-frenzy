// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the pages "Commands", "What's new" and "Credits".
//
// The texts of "What's new" are made by the build from the newest file in docs/release-notes/ (tools/ff/whats_new.py,
// FF_NEWS_* in 06-whats-new.j). Commands and credits are the map's own texts (war3map.wts).

globals
    framehandle array FF_IP_newsButton
    framehandle array FF_IP_newsBox
    framehandle FF_IP_newsFrom = null
    framehandle array FF_IP_newsBar
    integer FF_IP_newsPage = 0
    // on this player's screen: the list that is shown, and how often it is still put at its first line
    integer FF_IP_list = 1
    integer FF_IP_rewind = 0
    // more than any scroll bar has: the first line
    constant real FF_IP_FIRST_LINE = 999999.0
endglobals

// A box for a long text that scrolls; `number` tells the boxes' scroll bars apart.
function FF_IP_Box takes framehandle page, integer number, integer y, integer h returns framehandle
    local framehandle f = BlzCreateFrame("FFTextBox", page, 0, number)
    call FF_UI_Put(f, page, 0, y, FF_UI_PAGE_WIDTH, h)
    return f
endfunction

function FF_IP_Commands takes framehandle page returns nothing
    call BlzFrameSetText(FF_IP_Box(page, 3, 0, FF_UI_PAGE_HEIGHT), "TRIGSTR_711")
endfunction

function FF_IP_Credits takes framehandle page returns nothing
    call BlzFrameSetText(FF_IP_Box(page, 4, 0, FF_UI_PAGE_HEIGHT), "TRIGSTR_1060")
endfunction

// Shows list 1 (the newest version) or 2 (since the last stable version) on this player's screen.
// The second button is hidden when the release notes have one list.
function FF_IP_ShowNews takes integer list returns nothing
    set FF_IP_list = list
    set FF_IP_rewind = 5
    call BlzFrameSetVisible(FF_IP_newsBox[1], list == 1)
    call BlzFrameSetVisible(FF_IP_newsBox[2], list == 2)
    call BlzFrameSetText(FF_IP_newsFrom, "Changes since " + FF_NEWS_from[list])
    if list == 1 then
        call BlzFrameSetText(FF_IP_newsButton[1], FF_UI_GOLD + FF_NEWS_title[1] + "|r")
        call BlzFrameSetText(FF_IP_newsButton[2], FF_NEWS_title[2])
    else
        call BlzFrameSetText(FF_IP_newsButton[1], FF_NEWS_title[1])
        call BlzFrameSetText(FF_IP_newsButton[2], FF_UI_GOLD + FF_NEWS_title[2] + "|r")
    endif
endfunction

function FF_IP_OnNews takes nothing returns nothing
    local framehandle f = BlzGetTriggerFrame()
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_UI_Release(f)
        if f == FF_IP_newsButton[1] then
            call FF_IP_ShowNews(1)
        else
            call FF_IP_ShowNews(2)
        endif
    endif
    set f = null
endfunction

// The game opens a long text at its last line, and moves it only once it has been on the screen for a moment.
function FF_IP_OnTick takes nothing returns nothing
    if FF_IP_rewind > 0 then
        set FF_IP_rewind = FF_IP_rewind - 1
        call BlzFrameSetValue(FF_IP_newsBar[FF_IP_list], FF_IP_FIRST_LINE)
    endif
endfunction

// The page comes up at the first line of its list.
function FF_IP_OnTurn takes nothing returns nothing
    if FF_UI_shown > 0 and FF_UI_page[FF_UI_shown] == FF_IP_newsPage then
        set FF_IP_rewind = 5
    endif
endfunction

function FF_IP_News takes integer number returns nothing
    local framehandle page = FF_UI_pageFrame[number]
    local trigger clicks = CreateTrigger()
    local integer i = 1
    call TriggerAddAction(clicks, function FF_IP_OnNews)
    set FF_IP_newsButton[1] = FF_UI_Button("FFButton", page, "", 0, 0, 220, 40, clicks)
    set FF_IP_newsButton[2] = FF_UI_Button("FFButton", page, "", 230, 0, 220, 40, clicks)
    set FF_IP_newsFrom = FF_UI_Text("FFNote", page, "", 460, 0, 334, 40)
    set FF_IP_newsPage = number
    loop
        exitwhen i > 2
        set FF_IP_newsBox[i] = FF_IP_Box(page, i, 50, FF_UI_PAGE_HEIGHT - 50)
        set FF_IP_newsBar[i] = BlzGetFrameByName("FFTextBoxBar", i)
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > FF_NEWS_LINES
        call BlzFrameAddText(FF_IP_newsBox[FF_NEWS_list[i]], FF_NEWS_line[i])
        set i = i + 1
    endloop
    call BlzFrameSetVisible(FF_IP_newsButton[2], FF_NEWS_LISTS > 1)
    call FF_IP_ShowNews(1)
    call TriggerAddAction(FF_UI_turned, function FF_IP_OnTurn)
    call TimerStart(CreateTimer(), 0.10, true, function FF_IP_OnTick)
    set clicks = null
    set page = null
endfunction
