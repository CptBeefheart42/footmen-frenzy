// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the pages "Commands", "What's new" and "Credits".
//
// The build writes their texts: "What's new" from the newest file in docs/release-notes/ (FF_NEWS_* in 06-whats-new.j),
// the other two from war3map.wts and project.json (FF_INFO_* in 08-info-pages.j).
//
// The game opens a long text at its last line, and moves it only once it has been on the screen for a moment. So a page
// is put at its first line a few times after it came up.

globals
    // the boxes with a long text, the scroll bar of each, and the page it stands on
    framehandle array FF_IP_box
    framehandle array FF_IP_bar
    integer array FF_IP_page
    integer FF_IP_boxes = 0
    // the two lists of "What's new": their boxes and buttons
    integer array FF_IP_newsBox
    framehandle array FF_IP_newsButton
    framehandle FF_IP_newsFrom = null
    // on this player's screen: how often the texts are still put at their first line
    integer FF_IP_rewind = 0
    // more than any scroll bar has: the first line
    constant real FF_IP_FIRST_LINE = 999999.0
endglobals

// Adds a box for a long text that scrolls. Returns its number.
function FF_IP_Box takes integer page, integer y returns integer
    set FF_IP_boxes = FF_IP_boxes + 1
    set FF_IP_box[FF_IP_boxes] = BlzCreateFrame("FFTextBox", FF_UI_pageFrame[page], 0, FF_IP_boxes)
    set FF_IP_bar[FF_IP_boxes] = BlzGetFrameByName("FFTextBoxBar", FF_IP_boxes)
    set FF_IP_page[FF_IP_boxes] = page
    call FF_FR_Into(FF_IP_box[FF_IP_boxes], FF_UI_pageFrame[page], 0, y, FF_UI_PAGE_WIDTH, FF_UI_PAGE_HEIGHT - y)
    return FF_IP_boxes
endfunction

function FF_IP_Commands takes integer page returns nothing
    call FF_INFO_Commands(FF_IP_box[FF_IP_Box(page, 0)])
endfunction

function FF_IP_Credits takes integer page returns nothing
    call FF_INFO_Credits(FF_IP_box[FF_IP_Box(page, 0)])
endfunction

// Shows list 1 (the newest version) or 2 (since the last stable version) on this player's screen.
function FF_IP_ShowNews takes integer list returns nothing
    set FF_IP_rewind = 5
    call BlzFrameSetVisible(FF_IP_box[FF_IP_newsBox[list]], true)
    call BlzFrameSetVisible(FF_IP_box[FF_IP_newsBox[3 - list]], false)
    call BlzFrameSetText(FF_IP_newsFrom, "Changes since " + FF_NEWS_from[list])
    call BlzFrameSetText(FF_IP_newsButton[list], FF_UI_GOLD + FF_NEWS_title[list] + "|r")
    if FF_NEWS_LISTS > 1 then
        call BlzFrameSetText(FF_IP_newsButton[3 - list], FF_NEWS_title[3 - list])
    endif
endfunction

function FF_IP_OnNews takes nothing returns nothing
    local framehandle f = BlzGetTriggerFrame()
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_ReleaseKeys(f)
        if f == FF_IP_newsButton[1] then
            call FF_IP_ShowNews(1)
        else
            call FF_IP_ShowNews(2)
        endif
    endif
    set f = null
endfunction

// Puts the texts of the page on this player's screen at their first line.
function FF_IP_OnTick takes nothing returns nothing
    local integer i = 1
    if FF_IP_rewind == 0 then
        return
    endif
    set FF_IP_rewind = FF_IP_rewind - 1
    loop
        exitwhen i > FF_IP_boxes
        if FF_IP_page[i] == FF_UI_page[FF_UI_shown] then
            call BlzFrameSetValue(FF_IP_bar[i], FF_IP_FIRST_LINE)
        endif
        set i = i + 1
    endloop
endfunction

function FF_IP_OnTurn takes nothing returns nothing
    set FF_IP_rewind = 5
endfunction

// Fills the page "What's new". Its second button is hidden when the release notes have one list.
function FF_IP_News takes integer page returns nothing
    local framehandle frame = FF_UI_pageFrame[page]
    local trigger clicks = CreateTrigger()
    local integer i = 1
    call FF_NEWS_Init()
    call TriggerAddAction(clicks, function FF_IP_OnNews)
    set FF_IP_newsButton[1] = FF_UI_Button("FFButton", frame, "", 0, 0, 220, 40, clicks)
    set FF_IP_newsButton[2] = FF_UI_Button("FFButton", frame, "", 230, 0, 220, 40, clicks)
    set FF_IP_newsFrom = FF_UI_Text("FFNote", frame, "", 460, 0, 334, 40)
    set FF_IP_newsBox[1] = FF_IP_Box(page, 50)
    set FF_IP_newsBox[2] = FF_IP_Box(page, 50)
    loop
        exitwhen i > FF_NEWS_LINES
        call BlzFrameAddText(FF_IP_box[FF_IP_newsBox[FF_NEWS_list[i]]], FF_NEWS_line[i])
        set i = i + 1
    endloop
    call BlzFrameSetVisible(FF_IP_newsButton[2], FF_NEWS_LISTS > 1)
    call FF_IP_ShowNews(1)
    set clicks = null
    set frame = null
endfunction

// Puts every long text at its first line when its page comes up.
function FF_IP_Init takes nothing returns nothing
    call TriggerAddAction(FF_UI_turned, function FF_IP_OnTurn)
    call TimerStart(CreateTimer(), 0.10, true, function FF_IP_OnTick)
endfunction
