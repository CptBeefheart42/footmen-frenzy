// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): makes the end screen's pages and the strip that turns them, and shows
// a page.

globals
    // the bars above and below the pages; the strip that is on every page: a tab for each page between two arrows, the
    // button that ends the game, and in debug mode the one back to it
    framehandle FF_EP_topBar = null
    framehandle FF_EP_lowBar = null
    string array FF_EP_title
    framehandle array FF_EP_tab
    framehandle array FF_EP_tabBox
    framehandle array FF_EP_tabName
    framehandle FF_EP_back = null
    framehandle FF_EP_backIcon = null
    framehandle FF_EP_next = null
    framehandle FF_EP_nextIcon = null
    framehandle FF_EP_leave = null
    framehandle FF_EP_leaveName = null
    framehandle FF_EP_resume = null
    // which part of the pages is made next
    integer FF_EP_matchStep = 0
    integer FF_EP_restStep = 0
endglobals

// A place in the strip that turns the pages: with a click, or with the mouse wheel over it.
function FF_EP_Turner takes integer page, real x, real w returns framehandle
    local framehandle f = FF_EP_Press(page, x, 26.0, w, 52.0)
    call BlzTriggerRegisterFrameEvent(FF_FR_wheels, f, FRAMEEVENT_MOUSE_WHEEL)
    return f
endfunction

// The bars and the strip. A game without a winners' scene has no way to the first tab.
function FF_EP_MakeBars takes nothing returns nothing
    local integer i = 1
    set FF_EP_title[FF_EP_WINNERS] = "Winners"
    set FF_EP_title[FF_EP_MATCH] = "Match"
    set FF_EP_title[FF_EP_TEAMS] = "Teams"
    set FF_EP_title[FF_EP_STATS] = "Stats"
    set FF_EP_title[FF_EP_AWARDS] = "Awards"
    set FF_EP_topBar = FF_FR_Box(FF_EP_root, -600.0, 0.0, 3120.0, 104.0, FF_FR_INK)
    set FF_EP_lowBar = FF_FR_Box(FF_EP_root, -600.0, 896.0, 3120.0, 200.0, FF_FR_INK)
    call FF_FR_Box(FF_EP_root, 240.0, 26.0, 52.0, 52.0, FF_FR_BUTTON)
    call FF_FR_Box(FF_EP_root, 976.0, 26.0, 52.0, 52.0, FF_FR_BUTTON)
    set FF_EP_backIcon = FF_FR_Box(FF_EP_root, 244.0, 30.0, 44.0, 44.0, "war3mapImported\\ffleft.blp")
    set FF_EP_nextIcon = FF_FR_Box(FF_EP_root, 980.0, 30.0, 44.0, 44.0, "war3mapImported\\ffright.blp")
    set FF_EP_back = FF_EP_Turner(FF_EP_AFTER_FIRST, 240.0, 52.0)
    set FF_EP_next = FF_EP_Turner(FF_EP_BEFORE_LAST, 976.0, 52.0)
    loop
        exitwhen i > FF_EP_PAGES
        set FF_EP_tabBox[i] = FF_FR_Box(FF_EP_root, 160.0 + 136.0 * i, 26.0, 132.0, 52.0, FF_FR_PANEL)
        set FF_EP_tabName[i] = FF_FR_Text(FF_EP_root, 160.0 + 136.0 * i, 26.0, 132.0, 52.0, "Head26", TEXT_JUSTIFY_CENTER)
        set FF_EP_tab[i] = null
        if i >= FF_EP_first then
            set FF_EP_tab[i] = FF_EP_Turner(FF_EP_ALWAYS, 160.0 + 136.0 * i, 132.0)
        endif
        set i = i + 1
    endloop
    // not in the corner at the bottom: the game's hidden command buttons catch the mouse there
    call FF_FR_Box(FF_EP_root, 1496.0, 26.0, 184.0, 52.0, FF_FR_BUTTON)
    set FF_EP_leaveName = FF_FR_Text(FF_EP_root, 1496.0, 26.0, 184.0, 52.0, "Bold20", TEXT_JUSTIFY_CENTER)
    set FF_EP_leave = FF_EP_Press(FF_EP_ALWAYS, 1496.0, 26.0, 184.0, 52.0)
    set FF_EP_resume = null
    if FF_ES_goesOn then
        call FF_FR_Box(FF_EP_root, 1296.0, 26.0, 184.0, 52.0, FF_FR_BUTTON)
        call FF_FR_Write(FF_FR_Text(FF_EP_root, 1296.0, 26.0, 184.0, 52.0, "Bold20", TEXT_JUSTIFY_CENTER), FF_FR_WHITE, "Back to the game")
        set FF_EP_resume = FF_EP_Press(FF_EP_ALWAYS, 1296.0, 26.0, 184.0, 52.0)
    endif
endfunction

// The slot a player sees as "you" at first: their own, or for a watcher the first winner's.
function FF_EP_SlotOf takes integer watcher returns integer
    local integer slot = watcher + 1
    if slot <= 12 and FF_EV_here[slot] then
        return slot
    endif
    set slot = FF_EV_team[0] * 3 - 2
    loop
        exitwhen FF_EV_here[slot] or slot >= FF_EV_team[0] * 3
        set slot = slot + 1
    endloop
    return slot
endfunction

// Whose numbers this computer shows as "you".
function FF_EP_FindMe takes nothing returns nothing
    local integer me = GetPlayerId(GetLocalPlayer())
    set FF_EP_watcher = me >= 12 or not FF_EV_here[me + 1]
    set FF_EP_me = FF_EP_SlotOf(me)
endfunction

function FF_EP_MakePages takes nothing returns nothing
    local integer i = 1
    set FF_EP_root = FF_FR_Holder(BlzGetFrameByName("ConsoleUIBackdrop", 0))
    call FF_EP_FindMe()
    set FF_EP_mine = 0
    set FF_EP_matchStep = 0
    set FF_EP_restStep = 0
    loop
        exitwhen i > FF_EP_PAGES
        set FF_EP_page[i] = FF_FR_Holder(FF_EP_root)
        call BlzFrameSetVisible(FF_EP_page[i], false)
        set i = i + 1
    endloop
    call FF_EP_Box(FF_EP_MATCH, -600.0, 0.0, 3120.0, 1080.0, FF_FR_INK)
    call FF_EP_Box(FF_EP_STATS, -600.0, 0.0, 3120.0, 1080.0, FF_FR_INK)
endfunction

// Makes the next part of the pages; returns whether everything is there. The view (49b-endview.j) must be filled.
function FF_EP_Build takes integer step returns boolean
    if step == 0 then
        call FF_EP_MakePages()
        return false
    elseif FF_EP_restStep == 0 then
        if FF_EP_BuildMatch(FF_EP_matchStep) then
            set FF_EP_restStep = 1
        endif
        set FF_EP_matchStep = FF_EP_matchStep + 1
        return false
    endif
    set step = FF_EP_restStep
    set FF_EP_restStep = step + 1
    if step == 1 then
        call FF_EP_MakeTeams()
    elseif step == 2 then
        call FF_EP_MakeYou()
    elseif step == 3 then
        call FF_EP_MakeStats()
    elseif step <= 7 then
        call FF_EP_MakeRows(step - 4)
    elseif step == 8 then
        call FF_EP_ShowWho(FF_EP_me)
    elseif step <= 8 + FF_EP_awards then
        call FF_EP_MakeCard(step - 9)
    else
        call FF_EP_MakeAwards()
        call FF_EP_MakeBars()
        return true
    endif
    return false
endfunction

// The tab of the page on the screen is the only light one.
function FF_EP_ShowTabs takes integer page returns nothing
    local integer i = 1
    loop
        exitwhen i > FF_EP_PAGES
        if i == page then
            call BlzFrameSetTexture(FF_EP_tabBox[i], FF_FR_BEST, 0, true)
            call FF_FR_Write(FF_EP_tabName[i], FF_FR_DARK, FF_EP_title[i])
        else
            call BlzFrameSetTexture(FF_EP_tabBox[i], FF_FR_PANEL, 0, true)
            if i < FF_EP_first then
                call FF_FR_Write(FF_EP_tabName[i], FF_FR_OFF, FF_EP_title[i])
            else
                call FF_FR_Write(FF_EP_tabName[i], FF_FR_SOFT, FF_EP_title[i])
            endif
        endif
        set i = i + 1
    endloop
endfunction

// Turns this computer's screen to a page.
function FF_EP_Show takes integer page returns nothing
    local integer i = 1
    loop
        exitwhen i > FF_EP_PAGES
        call BlzFrameSetVisible(FF_EP_page[i], i == page)
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_EP_buttons
        call BlzFrameSetVisible(FF_EP_button[i], FF_EP_Pressable(i, page))
        set i = i + 1
    endloop
    call BlzFrameSetVisible(FF_EP_topBar, page > FF_EP_WINNERS)
    call BlzFrameSetVisible(FF_EP_lowBar, page == FF_EP_TEAMS or page == FF_EP_AWARDS)
    call BlzFrameSetVisible(FF_EP_backIcon, page > FF_EP_first)
    call BlzFrameSetVisible(FF_EP_nextIcon, page < FF_EP_PAGES)
    call FF_EP_ShowTabs(page)
endfunction

// Takes the pages and their buttons away from every screen.
function FF_EP_Hide takes nothing returns nothing
    call BlzFrameSetVisible(FF_EP_root, false)
    loop
        exitwhen FF_EP_buttons == 0
        set FF_EP_buttons = FF_EP_buttons - 1
        call BlzFrameSetVisible(FF_EP_button[FF_EP_buttons], false)
    endloop
endfunction

// Called from FF_ES_Init (49e-endshow.j), from a timer.
function FF_EP_Init takes nothing returns nothing
    call BlzLoadTOCFile("war3mapImported\\FFEnd.toc")
    call FF_EP_Names()
endfunction
