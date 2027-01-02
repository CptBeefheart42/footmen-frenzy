// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): what the pages of the end screen share.
//
//   1 Winners  the scene on the hill of gold (49c-winners.j)
//   2 Match    49da-endpage-match.j
//   3 Teams    49db-endpage-teams.j
//   4 Stats    49dc-endpage-stats.j
//   5 Awards   49dd-endpage-awards.j
//
// FF_EP_Build (49de-endpages-build.j) makes and fills the panels in small steps while the winners' scene runs, on every
// computer the same ones; every showing gets new ones (only debug mode shows the end screen more than once in a game).
// What a player sees depends on who they are (their own row, their own numbers) and on the page they are on, so texts,
// colours and visibility differ between computers. Nothing of the game itself is touched for one player only.

globals
    constant integer FF_EP_WINNERS = 1
    constant integer FF_EP_MATCH = 2
    constant integer FF_EP_TEAMS = 3
    constant integer FF_EP_STATS = 4
    constant integer FF_EP_AWARDS = 5
    constant integer FF_EP_PAGES = 5
    // the first page: a game nobody had a hero in has no winners' scene
    integer FF_EP_first = FF_EP_WINNERS
    // the slot this computer shows as "you"
    integer FF_EP_me = 0
    boolean FF_EP_watcher = false
    framehandle FF_EP_root = null
    framehandle array FF_EP_page
    // every place for the mouse, and the page it belongs to
    constant integer FF_EP_AFTER_FIRST = 6
    constant integer FF_EP_BEFORE_LAST = 7
    constant integer FF_EP_ALWAYS = 8
    framehandle array FF_EP_button
    integer array FF_EP_buttonOn
    integer FF_EP_buttons = 0
    // on the Teams page, for watchers only
    constant integer FF_EP_BROWSING = 9
endglobals

function FF_EP_Box takes integer page, real x, real y, real w, real h, string texture returns framehandle
    return FF_FR_Box(FF_EP_page[page], x, y, w, h, texture)
endfunction

// A text on a page. The template says font and size, "Head60", "Body20" or "Bold24" (FFEnd.fdf).
function FF_EP_Text takes integer page, real x, real y, real w, real h, string template, string color, string text returns framehandle
    local framehandle f = FF_FR_Text(FF_EP_page[page], x, y, w, h, template, TEXT_JUSTIFY_LEFT)
    call FF_FR_Write(f, color, text)
    return f
endfunction

function FF_EP_TextTo takes integer page, real x, real y, real w, real h, string template, string color, string text, textaligntype align returns framehandle
    local framehandle f = FF_FR_Text(FF_EP_page[page], x, y, w, h, template, align)
    call FF_FR_Write(f, color, text)
    return f
endfunction

// Notes a place for the mouse that is there on a page, or on several (FF_EP_AFTER_FIRST and the next ones).
function FF_EP_Keep takes framehandle f, integer page returns nothing
    call BlzFrameSetVisible(f, false)
    set FF_EP_button[FF_EP_buttons] = f
    set FF_EP_buttonOn[FF_EP_buttons] = page
    set FF_EP_buttons = FF_EP_buttons + 1
endfunction

// A place to click.
function FF_EP_Press takes integer page, real x, real y, real w, real h returns framehandle
    local framehandle f = FF_FR_Button(x, y, w, h)
    call FF_EP_Keep(f, page)
    return f
endfunction

// A place that shows a frame of the page while the mouse is over it.
function FF_EP_Hover takes integer page, real x, real y, real w, real h, framehandle shown returns nothing
    call FF_EP_Keep(FF_FR_Spot(x, y, w, h, shown), page)
endfunction

// Whether a place to click is there on a page.
function FF_EP_Pressable takes integer i, integer page returns boolean
    local integer on = FF_EP_buttonOn[i]
    if on == FF_EP_AFTER_FIRST then
        return page > FF_EP_first
    elseif on == FF_EP_BEFORE_LAST then
        return page < FF_EP_PAGES
    elseif on == FF_EP_BROWSING then
        return page == FF_EP_TEAMS and FF_EP_watcher
    endif
    return on == page or on == FF_EP_ALWAYS
endfunction

function FF_EP_HeroIcon takes integer slot returns string
    if FF_EV_heroId[slot] == 0 then
        return "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp"
    endif
    return BlzGetAbilityIcon(FF_EV_heroId[slot])
endfunction

function FF_EP_MyTeam takes nothing returns integer
    if FF_EP_watcher or FF_EP_me == 0 then
        return 0
    endif
    return (FF_EP_me - 1) / 3 + 1
endfunction

function FF_EP_IsMe takes integer slot returns boolean
    return slot == FF_EP_me and not FF_EP_watcher
endfunction

// "Won", "Out at 24:40", or nothing for a team that still plays (debug mode).
function FF_EP_TeamNote takes integer team returns string
    if FF_EV_place[team] == 1 then
        return "Won"
    elseif FF_EV_TeamOutAt(team) > FF_EV_length then
        return ""
    endif
    return "Out at " + FF_FR_Clock(FF_EV_TeamOutAt(team))
endfunction
