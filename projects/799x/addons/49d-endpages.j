// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the pages of the end screen.
//
//   1 Winners  the scene on the hill of gold (49c-winners.j); this file adds nothing to it
//   2 Match    every player's share of the gold value over the match as flowing bands in the players' colours, with the
//              match's events on them, on the time line below and in a list; the mouse shows how everybody stood
//   3 Teams    the four teams side by side, and the player's own numbers beside their rebuilt base; a watcher goes
//              through all players
//   4 Stats    everybody's numbers in one table; a click on a player shows what they were best at and their last items
//   5 Awards   up to six awards on cards of the same size, on each the hero of the player who won it
//
// FF_EP_Build makes and fills the panels in small steps while the winners' scene runs, on every computer the same ones;
// every showing gets new ones (only debug mode shows the end screen more than once in a game).
// What a player sees depends on who they are (their own row, their own numbers) and on the page they are on, so texts,
// colours and visibility differ between computers. Nothing of the game itself is touched for one player only.

globals
    constant integer FF_EP_PAGES = 5
    // the picture of the match: its place, the gaps between teams and between players, the time line and the list below it
    constant real FF_EP_CHART_X = 312.0
    constant real FF_EP_CHART_Y = 190.0
    constant real FF_EP_CHART_W = 1368.0
    constant real FF_EP_CHART_H = 440.0
    constant real FF_EP_GAP = 8.0
    constant real FF_EP_LINE = 2.0
    constant real FF_EP_LINE_Y = 652.0
    constant real FF_EP_LIST_Y = 706.0
    constant integer FF_EP_LIST_ROWS = 12
    // at how many places the mouse shows how everybody stood, and the panel's width
    constant integer FF_EP_SPOTS = 46
    constant real FF_EP_TIP_W = 250.0
    // the first page: a game nobody had a hero in has no winners' scene
    integer FF_EP_first = 1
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
    // Teams: the name below the hero, the ten tiles, and the arrows with which a watcher goes through the players
    framehandle FF_EP_youBar = null
    framehandle FF_EP_youName = null
    framehandle FF_EP_youHero = null
    framehandle FF_EP_youWho = null
    framehandle array FF_EP_youTop
    framehandle array FF_EP_youBig
    framehandle array FF_EP_youPlace
    framehandle array FF_EP_youPart
    framehandle array FF_EP_youMedal
    framehandle FF_EP_before = null
    framehandle FF_EP_after = null
    // Match
    // the players from top to bottom, and where each one's band begins and ends: FF_EP_top[point * 13 + slot]
    integer FF_EP_bands = 0
    integer array FF_EP_band
    real array FF_EP_top
    real array FF_EP_low
    // the lines at the places for the mouse, the one it is at (-1: none), and the panel beside it
    framehandle array FF_EP_spot
    integer FF_EP_spotNow = -1
    framehandle FF_EP_tip = null
    framehandle FF_EP_tipInside = null
    framehandle FF_EP_tipClock = null
    framehandle array FF_EP_tipTeam
    framehandle array FF_EP_tipShare
    // which part of the pages is made next
    integer FF_EP_matchStep = 0
    integer FF_EP_restStep = 0
    // Stats
    framehandle array FF_EP_row
    integer array FF_EP_rowSlot
    integer FF_EP_rows = 0
    framehandle array FF_EP_rowButton
    framehandle FF_EP_whoFace = null
    framehandle FF_EP_whoName = null
    framehandle FF_EP_whoLine = null
    framehandle array FF_EP_whoTop
    framehandle array FF_EP_whoBig
    framehandle array FF_EP_whoLow
    framehandle array FF_EP_whoItem
    framehandle array FF_EP_whoItemName
    integer FF_EP_who = 0
    // the numbers' names, the columns of the table and the tiles of the Teams page
    string array FF_EP_statName
    integer array FF_EP_tableKey
    real array FF_EP_tableRight
    integer array FF_EP_youKey
    // Awards: who won each one, and what for
    integer FF_EP_awards = 0
    integer array FF_EP_awardSlot
    integer array FF_EP_awardKey
    // an award's name in two lines and what its number counts
    string array FF_EP_awardTop
    string array FF_EP_awardLow
    string array FF_EP_awardFor
    // the awards' cards, all alike: where each one is, their size, and how wide the hero's place on them is
    real array FF_EP_cardX
    real array FF_EP_cardY
    constant real FF_EP_CARD_W = 466.0
    constant real FF_EP_CARD_H = 320.0
    constant real FF_EP_CARD_HERO = 214.0
    integer FF_EP_mine = 0
endglobals

//===========================================================================
// Pieces
//===========================================================================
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
        return page == 3 and FF_EP_watcher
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

// A place in the strip that turns the pages: with a click, or with the mouse wheel over it.
function FF_EP_Turner takes integer page, real x, real w returns framehandle
    local framehandle f = FF_EP_Press(page, x, 26.0, w, 52.0)
    call BlzTriggerRegisterFrameEvent(FF_FR_wheels, f, FRAMEEVENT_MOUSE_WHEEL)
    return f
endfunction

// The bars and the strip. A game without a winners' scene has no way to the first tab.
function FF_EP_MakeBars takes nothing returns nothing
    local integer i = 1
    set FF_EP_title[1] = "Winners"
    set FF_EP_title[2] = "Match"
    set FF_EP_title[3] = "Teams"
    set FF_EP_title[4] = "Stats"
    set FF_EP_title[5] = "Awards"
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

//===========================================================================
// Match
//===========================================================================
// Where a second of the match is on the picture.
function FF_EP_TimeX takes real second returns real
    return FF_EP_CHART_X + FF_EP_CHART_W * second / FF_EV_length
endfunction

// How many teams still play at a point: every one but the first costs a gap.
function FF_EP_Standing takes integer point returns integer
    local integer k = 0
    local integer n = 0
    local integer first
    loop
        exitwhen k >= FF_EV_teams
        set first = point * 13 + FF_EV_team[k] * 3 - 2
        if FF_EV_share[first] + FF_EV_share[first + 1] + FF_EV_share[first + 2] > 0.0 then
            set n = n + 1
        endif
        set k = k + 1
    endloop
    return n
endfunction

// Works out where every player's band begins and ends at a point, the winners at the top.
function FF_EP_PlaceBands takes integer point returns nothing
    local integer n = 0
    local integer at
    local real room = FF_EP_CHART_H - FF_EP_GAP * IMaxBJ(0, FF_EP_Standing(point) - 1)
    local real y = FF_EP_CHART_Y
    local real start = y
    loop
        exitwhen n >= FF_EP_bands
        set at = point * 13 + FF_EP_band[n]
        set FF_EP_top[at] = y
        set y = y + room * FF_EV_share[at]
        set FF_EP_low[at] = y
        set n = n + 1
        // the gap after a team
        if n < FF_EP_bands and (FF_EP_band[n] - 1) / 3 != (FF_EP_band[n - 1] - 1) / 3 then
            if y > start then
                set y = y + FF_EP_GAP
            endif
            set start = y
        endif
    endloop
endfunction

// The players from top to bottom: the teams by their place.
function FF_EP_OrderBands takes nothing returns nothing
    local integer k = 0
    local integer j
    set FF_EP_bands = 0
    loop
        exitwhen k >= FF_EV_teams
        set j = 0
        loop
            exitwhen j > 2
            if FF_EV_here[FF_EV_team[k] * 3 - 2 + j] then
                set FF_EP_band[FF_EP_bands] = FF_EV_team[k] * 3 - 2 + j
                set FF_EP_bands = FF_EP_bands + 1
            endif
            set j = j + 1
        endloop
        set k = k + 1
    endloop
    set k = 0
    loop
        exitwhen k >= FF_EV_points
        call FF_EP_PlaceBands(k)
        set k = k + 1
    endloop
endfunction

// Paints one colour from `from` down to an edge that runs straight from `left` to `right`: a rectangle, and a half-filled
// picture stretched to the slope. `slope` names that picture's colour.
function FF_EP_Paint takes real x, real w, real from, real left, real right, string flat, string slope returns nothing
    local real high = RMinBJ(left, right)
    local real deep = RMaxBJ(left, right) - high
    if high - from >= 0.4 then
        call FF_EP_Box(2, x, from, w, high - from + 0.4, flat)
    endif
    if deep >= 0.5 then
        if right > left then
            call FF_EP_Box(2, x, high, w, deep, "war3mapImported\\ffdn" + slope + ".blp")
        else
            call FF_EP_Box(2, x, high, w, deep, "war3mapImported\\ffup" + slope + ".blp")
        endif
    endif
endfunction

// Draws the bands between a point and the next one. From the bottom to the top every band is painted a little too high,
// and the line above it and the next band cover what is too much: so every edge is one clean slope.
function FF_EP_MakeStretch takes integer point returns nothing
    local real x = FF_EP_TimeX(FF_EV_pointAt[point])
    local real w = FF_EP_TimeX(FF_EV_pointAt[point + 1]) - x + 0.6
    local integer n = FF_EP_bands
    local integer a
    local integer b
    local integer below = 0
    local real left
    local real right
    if FF_EV_pointAt[point] == FF_EV_pointAt[point + 1] then
        return
    endif
    loop
        exitwhen n == 0
        set n = n - 1
        set a = point * 13 + FF_EP_band[n]
        set b = a + 13
        if FF_EV_share[a] > 0.0 then
            set left = RMaxBJ(FF_EP_top[a], FF_EP_low[a] - FF_EP_LINE)
            set right = RMaxBJ(FF_EP_top[b], FF_EP_low[b] - FF_EP_LINE)
            if below != 0 then
                call FF_EP_Paint(x, w, RMinBJ(left, right), FF_EP_top[point * 13 + below], FF_EP_top[point * 13 + 13 + below], FF_FR_INK, "ink")
            endif
            call FF_EP_Paint(x, w, RMinBJ(FF_EP_top[a], FF_EP_top[b]), left, right, FF_FR_Color(FF_EP_band[n]), FF_Pad2(FF_FR_ColorOf(FF_EP_band[n])))
            set below = FF_EP_band[n]
        endif
    endloop
endfunction

// The last point at or before a second, one that has another point after it.
function FF_EP_PointAt takes real second returns integer
    local integer point = 0
    loop
        exitwhen point + 2 >= FF_EV_points or FF_EV_pointAt[point + 1] > second
        set point = point + 1
    endloop
    return point
endfunction

// A value between two points, at a second.
function FF_EP_Between takes integer point, real second, real before, real after returns real
    return before + (after - before) * (second - FF_EV_pointAt[point]) / IMaxBJ(1, FF_EV_pointAt[point + 1] - FF_EV_pointAt[point])
endfunction

// The middle of a player's band at a second.
function FF_EP_MiddleAt takes integer slot, real second returns real
    local integer point = FF_EP_PointAt(second)
    local integer a = point * 13 + slot
    return FF_EP_Between(point, second, FF_EP_top[a] + FF_EP_low[a], FF_EP_top[a + 13] + FF_EP_low[a + 13]) / 2.0
endfunction

// Whether an event is drawn on its player's band; the others stand on the time line below the picture.
function FF_EP_OnBand takes integer i returns boolean
    return FF_EV_eventKind[i] == FF_ML_TIERED or FF_EV_eventKind[i] == FF_ML_LEVELED
endfunction

function FF_EP_EventIcon takes integer i returns string
    local integer kind = FF_EV_eventKind[i]
    local string name = "HelmutPurple"
    if kind == FF_ML_LEFT then
        return "war3mapImported\\ffdoor.blp"
    elseif FF_EV_eventId[i] != 0 then
        return BlzGetAbilityIcon(FF_EV_eventId[i])
    elseif kind == FF_ML_FIRST then
        set name = "ArcaniteMelee"
    elseif kind == FF_ML_SPREED then
        set name = "BloodLust"
    elseif kind == FF_ML_KOTH then
        set name = "HumanCaptureFlag"
    elseif kind == FF_ML_TRANSMUTE then
        set name = "Transmute"
    elseif kind == FF_ML_LEVELED then
        set name = "SelectHeroOn"
    elseif kind == FF_ML_FELL or kind == FF_ML_TIERED then
        set name = "HumanBarracks"
    endif
    return "ReplaceableTextures\\CommandButtons\\BTN" + name + ".blp"
endfunction

function FF_EP_ItemName takes integer id returns string
    if id == 'I002' then
        return "Ring of J33bus"
    elseif id == 'o00B' then
        return "Altar of the Gods"
    elseif id == 'I033' then
        return "Penguin Stone"
    elseif id == 'I00I' then
        return "Talisman of Chaos"
    elseif id == 'I005' then
        return "Healing Wards"
    endif
    return "Sword of 1000 Truths"
endfunction

function FF_EP_EventText takes integer i returns string
    local integer kind = FF_EV_eventKind[i]
    local integer n = FF_EV_eventN[i]
    local string who = "Team " + I2S(FF_EV_eventTeam[i])
    if FF_EV_eventSlot[i] > 0 then
        set who = FF_EV_name[FF_EV_eventSlot[i]]
    endif
    if kind == FF_ML_TIERED then
        return who + " T" + I2S(n) + " " + FF_ML_race[FF_ML_TroopOfBase(FF_EV_eventId[i])]
    elseif kind == FF_ML_LEVELED then
        return who + ": hero level " + I2S(n)
    elseif kind == FF_ML_FELL then
        return who + "'s base died"
    elseif kind == FF_ML_LEFT then
        return who + " left"
    elseif kind == FF_ML_KEYITEM then
        return who + ": " + FF_EP_ItemName(FF_EV_eventId[i])
    elseif kind == FF_ML_FIRST then
        return who + ": first hero kill"
    elseif kind == FF_ML_SPREED then
        return who + ": " + I2S(n) + " hero kills in a row"
    elseif kind == FF_ML_KOTH then
        return who + " holds the hill " + I2S(n) + " min"
    elseif kind == FF_ML_TRANSMUTE and n == 1 then
        return who + ": first transmute"
    elseif kind == FF_ML_TRANSMUTE then
        return who + ": " + FF_FR_Nth(n) + " transmute"
    elseif FF_EV_eventSlot[i] > 0 then
        return who + ": final strike"
    endif
    return who + " wins"
endfunction

// One line of the panel beside the mouse: a name at `x`, and at the right the share, whose text is returned.
function FF_EP_TipLine takes real y, real x, string template, string color, string name returns framehandle
    local framehandle f = FF_FR_Text(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, template, TEXT_JUSTIFY_LEFT)
    call FF_FR_Into(f, FF_EP_tip, x, y, 150.0, 24.0)
    call FF_FR_Write(f, color, name)
    set f = FF_FR_Text(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, template, TEXT_JUSTIFY_RIGHT)
    call FF_FR_Into(f, FF_EP_tip, FF_EP_TIP_W - 74.0, y, 60.0, 24.0)
    return f
endfunction

function FF_EP_WriteShare takes framehandle f, string color, real share returns nothing
    if share <= 0.0 then
        call FF_FR_Write(f, FF_FR_DIM, "out")
    else
        call FF_FR_Write(f, color, I2S(R2I(100.0 * share + 0.5)) + "%")
    endif
endfunction

// A small picture of an event in a frame: a fallen base in the dark with a skull on it, a tier or level with its number.
function FF_EP_Tile takes real x, real y, real size, string rim, string icon, integer kind, integer n returns nothing
    local real w = 15.0
    local string badge = FF_FR_TIER
    call FF_EP_Box(2, x, y, size, size, rim)
    call FF_EP_Box(2, x + 2.0, y + 2.0, size - 4.0, size - 4.0, icon)
    if kind == FF_ML_FELL then
        call FF_EP_Box(2, x + 2.0, y + 2.0, size - 4.0, size - 4.0, FF_FR_SHADE)
        call FF_EP_Box(2, x + 0.14 * size, y + 0.14 * size, 0.72 * size, 0.72 * size, "war3mapImported\\ffskull.blp")
    elseif (kind == FF_ML_TIERED or kind == FF_ML_LEVELED) and size >= 26.0 then
        if kind == FF_ML_LEVELED then
            set w = 21.0
            set badge = FF_FR_LEVEL
        endif
        call FF_EP_Box(2, x + size - w, y + size - 16.0, w, 16.0, badge)
        call FF_EP_TextTo(2, x + size - w - 4.0, y + size - 18.0, w + 8.0, 20.0, "Bold18", FF_FR_WHITE, I2S(n), TEXT_JUSTIFY_CENTER)
    endif
endfunction

// The heading, and what the small pictures mean.
function FF_EP_MakeMatch takes nothing returns nothing
    call FF_EP_Text(2, 240.0, 106.0, 900.0, 46.0, "Head36", FF_FR_WHITE, FF_EV_winner + " wins after " + FF_FR_Clock(FF_EV_length))
    call FF_EP_Text(2, 240.0, 150.0, 720.0, 28.0, "Body20", FF_FR_SOFT, "Share of gold value: gold sent to allies, upgrades and kills")
    call FF_EP_Tile(1062.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNHumanBarracks.blp", FF_ML_TIERED, 2)
    call FF_EP_Text(2, 1098.0, 150.0, 90.0, 28.0, "Body20", FF_FR_SOFT, "Base tier")
    call FF_EP_Tile(1192.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp", FF_ML_LEVELED, FF_ML_HERO_MARK)
    call FF_EP_Text(2, 1228.0, 150.0, 120.0, 28.0, "Body20", FF_FR_SOFT, "Hero level 16")
    call FF_EP_Tile(1362.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNHumanBarracks.blp", FF_ML_FELL, 0)
    call FF_EP_Text(2, 1398.0, 150.0, 90.0, 28.0, "Body20", FF_FR_SOFT, "Base died")
    call FF_EP_Tile(1496.0, 150.0, 28.0, FF_FR_TRACK, "war3mapImported\\ffdoor.blp", FF_ML_LEFT, 0)
    call FF_EP_Text(2, 1532.0, 150.0, 40.0, 28.0, "Body20", FF_FR_SOFT, "Left")
    call FF_EP_Tile(1580.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNPenguin.blp", FF_ML_KEYITEM, 0)
    call FF_EP_Text(2, 1616.0, 150.0, 70.0, 28.0, "Body20", FF_FR_SOFT, "Key item")
endfunction

// Every team's place at the left end of the picture, with a bracket around its players.
function FF_EP_MakeBrackets takes nothing returns nothing
    local integer k = 0
    local integer n = 0
    local integer team
    local real top
    local real low
    local string ink
    loop
        exitwhen k >= FF_EV_teams
        set team = FF_EV_team[k]
        set top = FF_EP_top[FF_EP_band[n]]
        loop
            set low = FF_EP_low[FF_EP_band[n]]
            set n = n + 1
            exitwhen n >= FF_EP_bands or (FF_EP_band[n] - 1) / 3 + 1 != team
        endloop
        set ink = FF_FR_WHITE
        if team == FF_EP_MyTeam() then
            set ink = FF_FR_LIME
        endif
        call FF_EP_Box(2, FF_EP_CHART_X - 9.0, top + 1.0, 4.0, low - top - 3.0, FF_FR_GREY)
        call FF_EP_Text(2, 240.0, (top + low) / 2.0 - 30.0, 60.0, 36.0, "Head30", ink, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(2, 240.0, (top + low) / 2.0 + 4.0, 60.0, 24.0, "Body18", ink, "Team " + I2S(team))
        set k = k + 1
    endloop
endfunction

// Whether a player has an event on their band between two places of the picture.
function FF_EP_Occupied takes integer slot, real from, real to returns boolean
    local integer i = 0
    local real x
    loop
        exitwhen i >= FF_EV_events
        if FF_EV_eventSlot[i] == slot and FF_EP_OnBand(i) then
            set x = FF_EP_TimeX(FF_EV_eventAt[i])
            if x > from - 14.0 and x < to + 14.0 then
                return true
            endif
        endif
        set i = i + 1
    endloop
    return false
endfunction

// Writes a player's name where their band has the most room for it, if there is any.
function FF_EP_MakeName takes integer slot returns nothing
    local string name = FF_EV_name[slot]
    local string color = FF_FR_WHITE
    local real need = 11.0 * StringLength(name) + 16.0
    local real best = 21.0
    local real x = 0.0
    local real y = 0.0
    local real top
    local real low
    local real from
    local real to
    local integer i = 0
    local integer j
    loop
        exitwhen i + 1 >= FF_EV_points
        set top = 0.0
        set low = 1080.0
        set from = FF_EP_TimeX(FF_EV_pointAt[i])
        set to = from
        set j = i
        loop
            exitwhen j >= FF_EV_points or to - from >= need or low - top <= best
            set top = RMaxBJ(top, FF_EP_top[j * 13 + slot])
            set low = RMinBJ(low, FF_EP_low[j * 13 + slot])
            set to = FF_EP_TimeX(FF_EV_pointAt[j])
            set j = j + 1
        endloop
        if to - from >= need and low - top > best and not FF_EP_Occupied(slot, (from + to - need) / 2.0, (from + to + need) / 2.0) then
            set best = low - top
            set x = (from + to) / 2.0
            set y = (top + low) / 2.0
        endif
        set i = i + 1
    endloop
    if x > 0.0 then
        if FF_FR_DarkOn(slot) then
            set color = FF_FR_DARK
        endif
        call FF_EP_TextTo(2, x - need, y - 14.0, 2.0 * need, 27.0, "Bold20", color, name, TEXT_JUSTIFY_CENTER)
    endif
endfunction

// The base tiers and hero levels on the bands from event `i` on, six at a time.
function FF_EP_MakeMarks takes integer i returns nothing
    local integer last = i + 6
    local real y
    loop
        exitwhen i >= last or i >= FF_EV_events
        if FF_EP_OnBand(i) then
            set y = FF_EP_MiddleAt(FF_EV_eventSlot[i], FF_EV_eventAt[i])
            set y = RMaxBJ(FF_EP_CHART_Y + 16.0, RMinBJ(FF_EP_CHART_Y + FF_EP_CHART_H - 16.0, y))
            call FF_EP_Tile(FF_EP_TimeX(FF_EV_eventAt[i]) - 16.0, y - 16.0, 32.0, FF_FR_INK, FF_EP_EventIcon(i), FF_EV_eventKind[i], FF_EV_eventN[i])
        endif
        set i = i + 1
    endloop
endfunction

// The time line below the picture, with everything that is not on a band, in the colour of whose event it is.
function FF_EP_MakeTimeLine takes nothing returns nothing
    local integer i = 0
    local string rim
    call FF_EP_Box(2, FF_EP_CHART_X, FF_EP_LINE_Y - 1.0, FF_EP_CHART_W, 3.0, FF_FR_TRACK)
    loop
        exitwhen i > 4
        call FF_EP_TextTo(2, FF_EP_CHART_X + FF_EP_CHART_W * i / 4.0 - 50.0, FF_EP_LINE_Y + 19.0, 100.0, 24.0, "Body18", FF_FR_SOFT, FF_FR_Clock(FF_EV_length * i / 4), TEXT_JUSTIFY_CENTER)
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_EV_events
        if not FF_EP_OnBand(i) then
            set rim = FF_FR_BEST
            if FF_EV_eventSlot[i] > 0 then
                set rim = FF_FR_Color(FF_EV_eventSlot[i])
            endif
            call FF_EP_Tile(RMinBJ(1680.0, FF_EP_TimeX(FF_EV_eventAt[i])) - 17.0, FF_EP_LINE_Y - 17.0, 34.0, rim, FF_EP_EventIcon(i), FF_EV_eventKind[i], FF_EV_eventN[i])
        endif
        set i = i + 1
    endloop
endfunction

// Whether an event is on the list below. When there are too many, the lowest base tiers go first, then the hero levels,
// the holds of the hill, the sprees and the key items. Fallen bases, leavers and the end always stay.
function FF_EP_Listed takes integer i, integer above returns boolean
    local integer kind = FF_EV_eventKind[i]
    if FF_EP_OnBand(i) then
        return FF_EV_eventN[i] > above
    elseif kind == FF_ML_KOTH then
        return above <= FF_ML_HERO_MARK
    elseif kind == FF_ML_SPREED then
        return above <= FF_ML_HERO_MARK + 1
    elseif kind == FF_ML_KEYITEM then
        return above <= FF_ML_HERO_MARK + 2
    endif
    return true
endfunction

function FF_EP_CountListed takes integer above returns integer
    local integer i = 0
    local integer n = 0
    loop
        exitwhen i >= FF_EV_events
        if FF_EP_Listed(i, above) then
            set n = n + 1
        endif
        set i = i + 1
    endloop
    return n
endfunction

// One of the four columns of the list of events, in the order of the match.
function FF_EP_MakeList takes integer column returns nothing
    local integer above = 0
    local integer i = 0
    local integer n = 0
    local integer rows
    local real x = 240.0 + 364.0 * column
    local real y
    local string rim
    loop
        exitwhen above > FF_ML_HERO_MARK + 2 or FF_EP_CountListed(above) <= 4 * FF_EP_LIST_ROWS
        set above = above + 1
    endloop
    set rows = IMinBJ(FF_EP_LIST_ROWS, IMaxBJ(6, (FF_EP_CountListed(above) + 3) / 4))
    loop
        exitwhen i >= FF_EV_events or n >= (column + 1) * rows
        if FF_EP_Listed(i, above) then
            if n >= column * rows then
                set y = FF_EP_LIST_Y + 27.0 * (n - column * rows)
                set rim = FF_FR_BEST
                if FF_EV_eventSlot[i] > 0 then
                    set rim = FF_FR_Color(FF_EV_eventSlot[i])
                endif
                call FF_EP_TextTo(2, x - 6.0, y, 50.0, 26.0, "Body18", FF_FR_DIM, FF_FR_Clock(FF_EV_eventAt[i]), TEXT_JUSTIFY_RIGHT)
                call FF_EP_Tile(x + 52.0, y + 1.0, 24.0, rim, FF_EP_EventIcon(i), FF_EV_eventKind[i], 0)
                call FF_EP_Text(2, x + 84.0, y, 276.0, 26.0, "Body18", FF_FR_WHITE, FF_EP_EventText(i))
            endif
            set n = n + 1
        endif
        set i = i + 1
    endloop
endfunction

// The panel that says how everybody stood where the mouse is: a line for every team and every player. Its places are
// counted from the panel's corner, because it follows the mouse.
function FF_EP_MakeTip takes nothing returns nothing
    local integer n = 0
    local integer slot
    local integer team = 0
    local real y = 40.0
    set FF_EP_tip = FF_EP_Box(2, 0.0, 0.0, FF_EP_TIP_W, 100.0, FF_FR_BUTTON)
    call FF_FR_Into(FF_FR_Box(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, FF_FR_INK), FF_EP_tip, 2.0, 2.0, FF_EP_TIP_W - 4.0, 30.0)
    set FF_EP_tipClock = FF_FR_Text(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, "Bold20", TEXT_JUSTIFY_LEFT)
    call FF_FR_Into(FF_EP_tipClock, FF_EP_tip, 14.0, 4.0, FF_EP_TIP_W - 28.0, 28.0)
    set FF_EP_tipInside = FF_FR_Box(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, FF_FR_INK)
    loop
        exitwhen n >= FF_EP_bands
        set slot = FF_EP_band[n]
        if (slot - 1) / 3 + 1 != team then
            set team = (slot - 1) / 3 + 1
            set FF_EP_tipTeam[team] = FF_EP_TipLine(y, 14.0, "Bold18", FF_FR_WHITE, FF_FR_Nth(FF_EV_place[team]) + ", team " + I2S(team))
            set y = y + 26.0
        endif
        call FF_FR_Into(FF_FR_Box(FF_EP_tip, 0.0, 0.0, 1.0, 1.0, FF_FR_Color(slot)), FF_EP_tip, 26.0, y + 5.0, 14.0, 14.0)
        set FF_EP_tipShare[slot] = FF_EP_TipLine(y, 48.0, "Body18", FF_FR_SOFT, FF_EV_name[slot])
        set y = y + 24.0
        set n = n + 1
    endloop
    call FF_FR_Into(FF_EP_tipInside, FF_EP_tip, 2.0, 32.0, FF_EP_TIP_W - 4.0, y - 24.0)
    call BlzFrameSetSize(FF_EP_tip, FF_EP_TIP_W / 1800.0, (y + 10.0) / 1800.0)
    call BlzFrameSetVisible(FF_EP_tip, false)
endfunction

// The places the mouse can be at over the picture: the game shows a place's line while the mouse is over it.
function FF_EP_MakeSpots takes nothing returns nothing
    local integer i = 0
    local real w = FF_EP_CHART_W / FF_EP_SPOTS
    loop
        exitwhen i >= FF_EP_SPOTS
        set FF_EP_spot[i] = FF_EP_Box(2, FF_EP_CHART_X + (i + 0.5) * w - 1.0, FF_EP_CHART_Y, 2.0, FF_EP_CHART_H, FF_FR_BEST)
        call FF_EP_Hover(2, FF_EP_CHART_X + i * w, FF_EP_CHART_Y, w, FF_EP_CHART_H, FF_EP_spot[i])
        set i = i + 1
    endloop
    set FF_EP_spotNow = -1
endfunction

// Fills the panel for a place and puts it beside the line, on the side with more room.
function FF_EP_ShowSpot takes integer i returns nothing
    local real second = (i + 0.5) * FF_EV_length / FF_EP_SPOTS
    local integer point = FF_EP_PointAt(second)
    local real x = FF_EP_TimeX(second)
    local integer n = 0
    local integer slot
    local real share
    local real array sum
    call FF_FR_Write(FF_EP_tipClock, FF_FR_WHITE, FF_FR_Clock(R2I(second)))
    loop
        exitwhen n >= FF_EP_bands
        set slot = FF_EP_band[n]
        set share = FF_EP_Between(point, second, FF_EV_share[point * 13 + slot], FF_EV_share[point * 13 + 13 + slot])
        set sum[(slot - 1) / 3 + 1] = sum[(slot - 1) / 3 + 1] + share
        call FF_EP_WriteShare(FF_EP_tipShare[slot], FF_FR_SOFT, share)
        set n = n + 1
    endloop
    set n = 0
    loop
        exitwhen n >= FF_EV_teams
        call FF_EP_WriteShare(FF_EP_tipTeam[FF_EV_team[n]], FF_FR_WHITE, sum[FF_EV_team[n]])
        set n = n + 1
    endloop
    set x = x + 14.0
    if x + FF_EP_TIP_W > 1680.0 then
        set x = x - 28.0 - FF_EP_TIP_W
    endif
    call BlzFrameClearAllPoints(FF_EP_tip)
    call BlzFrameSetAbsPoint(FF_EP_tip, FRAMEPOINT_TOPLEFT, (x - 240.0) / 1800.0, 0.6 - (FF_EP_CHART_Y - 8.0) / 1800.0)
endfunction

// Follows the mouse over the picture.
function FF_EP_DrawMatch takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_EP_SPOTS or BlzFrameIsVisible(FF_EP_spot[i])
        set i = i + 1
    endloop
    if i == FF_EP_SPOTS then
        set i = -1
    endif
    if i != FF_EP_spotNow then
        set FF_EP_spotNow = i
        if i >= 0 then
            call FF_EP_ShowSpot(i)
        endif
        call BlzFrameSetVisible(FF_EP_tip, i >= 0)
    endif
endfunction

// Makes the next part of the Match page; returns whether it is all there.
function FF_EP_BuildMatch takes integer step returns boolean
    local integer marks = (FF_EV_events + 5) / 6
    if step == 0 then
        call FF_EP_OrderBands()
        call FF_EP_MakeMatch()
        call FF_EP_MakeBrackets()
        return false
    endif
    set step = step - 1
    if step < FF_EV_points - 1 then
        call FF_EP_MakeStretch(step)
        return false
    endif
    set step = step - FF_EV_points + 1
    if step < FF_EP_bands then
        call FF_EP_MakeName(FF_EP_band[step])
        return false
    endif
    set step = step - FF_EP_bands
    if step < marks then
        call FF_EP_MakeMarks(6 * step)
        return false
    endif
    set step = step - marks
    if step == 0 then
        call FF_EP_MakeTimeLine()
    elseif step <= 4 then
        call FF_EP_MakeList(step - 1)
    elseif step == 5 then
        call FF_EP_MakeSpots()
    else
        call FF_EP_MakeTip()
        return true
    endif
    return false
endfunction

//===========================================================================
// Teams
//===========================================================================
// The numbers the pages use: their names, the table's columns with their right edges, the tiles beside the own base.
function FF_EP_Column takes integer i, integer key, real right returns nothing
    set FF_EP_tableKey[i] = key
    set FF_EP_tableRight[i] = right
endfunction

function FF_EP_AwardWords takes integer key, string top, string low, string what returns nothing
    set FF_EP_awardTop[key] = top
    set FF_EP_awardLow[key] = low
    set FF_EP_awardFor[key] = what
endfunction

function FF_EP_Names takes nothing returns nothing
    call FF_EP_AwardWords(FF_ML_DENIED, "Nothing", "for you", "own units denied")
    call FF_EP_AwardWords(FF_ML_TRANSMUTES, "Golden", "touch", "transmutes landed")
    call FF_EP_AwardWords(FF_ML_HLOST, "Hard", "to kill", "heroes lost (the fewest)")
    call FF_EP_AwardWords(FF_ML_SENT, "Team", "bank", "gold sent to allies")
    call FF_EP_AwardWords(FF_ML_HILL, "King of", "the Hill", "gold for each player")
    call FF_EP_AwardWords(FF_ML_HKILLS, "Hero", "slayer", "heroes killed")
    set FF_EP_statName[FF_ML_KILLS] = "Units killed"
    set FF_EP_statName[FF_ML_LOST] = "Units lost"
    set FF_EP_statName[FF_ML_HKILLS] = "Heroes killed"
    set FF_EP_statName[FF_ML_HLOST] = "Heroes lost"
    set FF_EP_statName[FF_ML_RAZED] = "Buildings razed"
    set FF_EP_statName[FF_ML_NET] = "Gold to allies"
    set FF_EP_statName[FF_ML_TECH] = "Upgrade gold"
    set FF_EP_statName[FF_ML_ITEMS] = "Item gold"
    set FF_EP_statName[FF_ML_TRANSMUTES] = "Transmutes"
    set FF_EP_statName[FF_ML_HILL] = "Hill gold"
    set FF_EP_statName[FF_ML_DENIED] = "Units denied"
    call FF_EP_Column(0, FF_ML_KILLS, 800.0)
    call FF_EP_Column(1, FF_ML_LOST, 868.0)
    call FF_EP_Column(2, FF_ML_HKILLS, 938.0)
    call FF_EP_Column(3, FF_ML_HLOST, 1006.0)
    call FF_EP_Column(4, FF_ML_RAZED, 1088.0)
    call FF_EP_Column(5, 0, 1208.0)
    call FF_EP_Column(6, FF_ML_NET, 1318.0)
    call FF_EP_Column(7, FF_ML_TECH, 1397.0)
    call FF_EP_Column(8, FF_ML_ITEMS, 1468.0)
    call FF_EP_Column(9, FF_ML_TRANSMUTES, 1533.0)
    call FF_EP_Column(10, FF_ML_HILL, 1599.0)
    call FF_EP_Column(11, FF_ML_DENIED, 1668.0)
    set FF_EP_youKey[0] = FF_ML_KILLS
    set FF_EP_youKey[1] = FF_ML_HKILLS
    set FF_EP_youKey[2] = FF_ML_RAZED
    set FF_EP_youKey[3] = FF_ML_NET
    set FF_EP_youKey[4] = FF_ML_DENIED
    set FF_EP_youKey[5] = FF_ML_LOST
    set FF_EP_youKey[6] = FF_ML_HLOST
    set FF_EP_youKey[7] = FF_ML_TECH
    set FF_EP_youKey[8] = FF_ML_ITEMS
    set FF_EP_youKey[9] = FF_ML_HILL
endfunction

// One team's number in the table of teams, with a bar as long as its part of the best team's.
function FF_EP_TeamCell takes integer team, integer key, real x, real y returns nothing
    local integer n = FF_EV_TeamStat(team, key)
    local integer best = 1
    local integer other = 1
    local string color = FF_FR_SOFT
    local string bar = FF_FR_GREY
    local string text = FF_FR_Number(n)
    if key == FF_ML_HILL or key == FF_ML_TECH then
        set text = FF_FR_Short(n)
    endif
    loop
        exitwhen other > 4
        set best = IMaxBJ(best, FF_EV_TeamStat(other, key))
        set other = other + 1
    endloop
    if n == best then
        set color = FF_FR_WHITE
        set bar = FF_FR_BEST
    elseif team == FF_EP_MyTeam() then
        set bar = FF_FR_GREEN
    endif
    call FF_EP_Text(3, x, y + 9.0, 130.0, 30.0, "Bold24", color, text)
    call FF_EP_Box(3, x, y + 43.0, 112.0, 6.0, FF_FR_INK)
    if n > 0 then
        call FF_EP_Box(3, x, y + 43.0, RMaxBJ(2.0, 112.0 * n / best), 6.0, bar)
    endif
endfunction

function FF_EP_TeamHead takes integer i, integer key returns nothing
    local integer k = 0
    call FF_EP_Text(3, 1000.0 + 132.0 * i, 124.0, 132.0, 72.0, "Body18", FF_FR_SOFT, FF_EP_statName[key])
    loop
        exitwhen k >= FF_EV_teams
        call FF_EP_TeamCell(FF_EV_team[k], key, 1000.0 + 132.0 * i, 196.0 + 64.0 * k)
        set k = k + 1
    endloop
endfunction

function FF_EP_MakeTeams takes nothing returns nothing
    local integer k = 0
    local integer team
    local real y
    local string panel
    local string name
    call FF_EP_Box(3, 724.0, 124.0, 956.0, 336.0, FF_FR_PANEL)
    call FF_EP_Text(3, 744.0, 124.0, 250.0, 72.0, "Head36", FF_FR_WHITE, "Teams")
    loop
        exitwhen k >= FF_EV_teams
        set team = FF_EV_team[k]
        set y = 196.0 + 64.0 * k
        set panel = FF_FR_RAISED
        set name = "Team " + I2S(team)
        if team == FF_EP_MyTeam() then
            set panel = FF_FR_MINE2
            set name = name + ", yours"
        endif
        call FF_EP_Box(3, 724.0, y, 956.0, 60.0, panel)
        call FF_EP_Text(3, 744.0, y, 90.0, 60.0, "Head42", FF_FR_WHITE, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(3, 836.0, y + 4.0, 160.0, 28.0, "Bold22", FF_FR_WHITE, name)
        call FF_EP_Text(3, 836.0, y + 31.0, 160.0, 24.0, "Body18", FF_FR_SOFT, FF_EP_TeamNote(team))
        set k = k + 1
    endloop
    call FF_EP_TeamHead(0, FF_ML_KILLS)
    call FF_EP_TeamHead(1, FF_ML_HKILLS)
    call FF_EP_TeamHead(2, FF_ML_RAZED)
    call FF_EP_TeamHead(3, FF_ML_HILL)
    call FF_EP_TeamHead(4, FF_ML_TECH)
endfunction

// What a tile says below its place: the player's part of the team, or how the gold with the allies went. Nothing for a 0.
function FF_EP_PartOf takes integer slot, integer key returns string
    local integer all = FF_EV_TeamStat((slot - 1) / 3 + 1, key)
    if FF_EV_Stat(slot, key) == 0 or (key != FF_ML_NET and all <= 0) then
        return ""
    elseif key == FF_ML_NET then
        if FF_EV_Stat(slot, key) < 0 then
            return "Minus gold sent"
        endif
        return "Minus gold received"
    endif
    return I2S((200 * FF_EV_Stat(slot, key) + all) / (2 * all)) + "% of the team"
endfunction

// Whether a player was there until the match was nearly over: only then few losses are a merit.
function FF_EP_Stayed takes integer slot returns boolean
    return FF_EV_outAt[slot] == 0 or 10 * FF_EV_outAt[slot] >= 9 * FF_EV_length
endfunction

// The medal a player gets for a number: 1 gold, 2 silver, 3 bronze, 0 none. The last of all never gets one.
function FF_EP_Medal takes integer slot, integer key returns integer
    local integer place = FF_EV_Rank(slot, key)
    if place > 3 or place >= FF_EV_players then
        return 0
    elseif FF_EV_FewIsGood(key) and not FF_EP_Stayed(slot) then
        return 0
    elseif not FF_EV_FewIsGood(key) and FF_EV_Stat(slot, key) <= 0 then
        return 0
    endif
    return place
endfunction

function FF_EP_MedalIcon takes integer medal returns string
    return "war3mapImported\\ffmedal" + I2S(medal) + ".blp"
endfunction

// Writes the player this computer shows (FF_EP_me) onto the Teams page: the name below the hero, and ten numbers with the
// player's place among all and a medal for the first three.
function FF_EP_ShowYou takes nothing returns nothing
    local integer i = 0
    local integer key
    local integer n
    local integer medal
    local string text
    local string name
    call BlzFrameSetTexture(FF_EP_youBar, FF_FR_Color(FF_EP_me), 0, true)
    call FF_FR_Write(FF_EP_youName, FF_FR_WHITE, FF_EV_name[FF_EP_me])
    call FF_FR_Write(FF_EP_youHero, FF_FR_SOFT, FF_EV_HeroLine(FF_EP_me))
    if FF_EP_watcher then
        call FF_FR_Write(FF_EP_youWho, FF_FR_WHITE, FF_EV_name[FF_EP_me])
    else
        call FF_FR_Write(FF_EP_youWho, FF_FR_WHITE, "You")
    endif
    loop
        exitwhen i > 9
        set key = FF_EP_youKey[i]
        set n = FF_EV_Stat(FF_EP_me, key)
        set medal = FF_EP_Medal(FF_EP_me, key)
        set text = FF_FR_Nth(FF_EV_Rank(FF_EP_me, key)) + " of " + I2S(FF_EV_players)
        set name = FF_EP_statName[key]
        if key == FF_ML_NET and n < 0 then
            set name = "Gold from allies"
        endif
        if n == 0 and medal == 0 then
            // everybody without any shares that place
            set text = "None"
        endif
        call FF_FR_Write(FF_EP_youTop[i], FF_FR_WHITE, name)
        call FF_FR_Write(FF_EP_youBig[i], FF_FR_WHITE, FF_FR_Number(IAbsBJ(n)))
        call FF_FR_Write(FF_EP_youPlace[i], FF_FR_WHITE, text)
        call FF_FR_Write(FF_EP_youPart[i], FF_FR_SOFT, FF_EP_PartOf(FF_EP_me, key))
        call BlzFrameSetVisible(FF_EP_youMedal[i], medal > 0)
        if medal > 0 then
            call BlzFrameSetTexture(FF_EP_youMedal[i], FF_EP_MedalIcon(medal), 0, true)
        endif
        set i = i + 1
    endloop
endfunction

// An arrow beside the name below the hero, there for watchers only.
function FF_EP_MakeBrowser takes real x, string icon returns framehandle
    call BlzFrameSetVisible(FF_EP_Box(3, x, 800.0, 48.0, 84.0, FF_FR_BUTTON), FF_EP_watcher)
    call BlzFrameSetVisible(FF_EP_Box(3, x + 2.0, 820.0, 44.0, 44.0, icon), FF_EP_watcher)
    return FF_EP_Press(FF_EP_BROWSING, x, 800.0, 48.0, 84.0)
endfunction

// The lower half of the Teams page: one player, for a watcher any of them.
function FF_EP_MakeYou takes nothing returns nothing
    local integer i = 0
    local real x
    local real y
    call FF_EP_Box(3, 292.0, 800.0, 340.0, 84.0, FF_FR_INK)
    set FF_EP_youBar = FF_EP_Box(3, 292.0, 800.0, 340.0, 6.0, FF_FR_INK)
    set FF_EP_youName = FF_EP_TextTo(3, 292.0, 810.0, 340.0, 38.0, "Bold30", FF_FR_WHITE, "", TEXT_JUSTIFY_CENTER)
    set FF_EP_youHero = FF_EP_TextTo(3, 292.0, 848.0, 340.0, 28.0, "Body20", FF_FR_SOFT, "", TEXT_JUSTIFY_CENTER)
    set FF_EP_before = FF_EP_MakeBrowser(240.0, "war3mapImported\\ffleft.blp")
    set FF_EP_after = FF_EP_MakeBrowser(636.0, "war3mapImported\\ffright.blp")
    call FF_EP_Box(3, 724.0, 472.0, 956.0, 52.0, FF_FR_MINE)
    set FF_EP_youWho = FF_EP_Text(3, 744.0, 472.0, 340.0, 52.0, "Head30", FF_FR_WHITE, "")
    call FF_EP_TextTo(3, 1080.0, 472.0, 580.0, 52.0, "Body20", FF_FR_WHITE, "Place among all " + I2S(FF_EV_players) + " players, and share of the team", TEXT_JUSTIFY_RIGHT)
    loop
        exitwhen i > 9
        set x = 724.0 + 192.8 * ModuloInteger(i, 5)
        set y = 532.0 + 180.0 * (i / 5)
        call FF_EP_Box(3, x, y, 184.8, 172.0, FF_FR_PANEL)
        set FF_EP_youMedal[i] = FF_EP_Box(3, x + 126.0, y + 86.0, 50.0, 50.0, FF_FR_PANEL)
        set FF_EP_youTop[i] = FF_EP_Text(3, x + 16.0, y + 10.0, 166.0, 28.0, "Body20", FF_FR_WHITE, "")
        set FF_EP_youBig[i] = FF_EP_Text(3, x + 16.0, y + 40.0, 166.0, 56.0, "Head46", FF_FR_WHITE, "")
        set FF_EP_youPlace[i] = FF_EP_Text(3, x + 16.0, y + 106.0, 166.0, 28.0, "Bold20", FF_FR_WHITE, "")
        set FF_EP_youPart[i] = FF_EP_Text(3, x + 16.0, y + 134.0, 166.0, 26.0, "Body18", FF_FR_SOFT, "")
        set i = i + 1
    endloop
    call FF_EP_ShowYou()
endfunction

//===========================================================================
// Stats
//===========================================================================
function FF_EP_TableHead takes integer i, string top, string low returns nothing
    call FF_EP_TextTo(4, FF_EP_tableRight[i] - 120.0, 186.0, 120.0, 22.0, "Body18", FF_FR_SOFT, top, TEXT_JUSTIFY_RIGHT)
    call FF_EP_TextTo(4, FF_EP_tableRight[i] - 120.0, 206.0, 120.0, 22.0, "Body18", FF_FR_SOFT, low, TEXT_JUSTIFY_RIGHT)
endfunction

function FF_EP_MakeStats takes nothing returns nothing
    local integer k = 0
    local integer team
    local real y
    local string panel
    local string ink
    set FF_EP_rows = 0
    call FF_EP_Text(4, 240.0, 114.0, 760.0, 66.0, "Head54", FF_FR_WHITE, FF_EV_winner + " wins")
    call FF_EP_TextTo(4, 1100.0, 132.0, 400.0, 32.0, "Body20", FF_FR_WHITE, "Click a player for their best numbers", TEXT_JUSTIFY_RIGHT)
    call FF_EP_Box(4, 1524.0, 134.0, 156.0, 30.0, FF_FR_BEST)
    call FF_EP_TextTo(4, 1524.0, 134.0, 156.0, 30.0, "Bold20", FF_FR_DARK, "Best of all " + I2S(FF_EV_players), TEXT_JUSTIFY_CENTER)
    call FF_EP_Text(4, 418.0, 186.0, 160.0, 42.0, "Body18", FF_FR_SOFT, "Player")
    call FF_EP_Text(4, 648.0, 186.0, 100.0, 42.0, "Body18", FF_FR_SOFT, "Medals")
    call FF_EP_TableHead(0, "Units", "killed")
    call FF_EP_TableHead(1, "Units", "lost")
    call FF_EP_TableHead(2, "Heroes", "killed")
    call FF_EP_TableHead(3, "Heroes", "lost")
    call FF_EP_TableHead(4, "Buildings", "razed")
    call FF_EP_TableHead(5, "Race and", "base tier")
    call FF_EP_TableHead(6, "Gold with", "allies")
    call FF_EP_TableHead(7, "Upgrade", "gold")
    call FF_EP_TableHead(8, "Item", "gold")
    call FF_EP_TableHead(9, "Trans-", "mutes")
    call FF_EP_TableHead(10, "Hill", "gold")
    call FF_EP_TableHead(11, "Units", "denied")
    loop
        exitwhen k >= FF_EV_teams
        set team = FF_EV_team[k]
        set y = 230.0 + 140.0 * k
        set panel = FF_FR_RAISED
        set ink = FF_FR_WHITE
        if FF_EV_place[team] == 1 then
            set panel = FF_FR_BEST
            set ink = FF_FR_DARK
        elseif team == FF_EP_MyTeam() then
            set panel = FF_FR_MINE
        endif
        call FF_EP_Box(4, 240.0, y, 122.0, 132.0, panel)
        call FF_EP_Text(4, 250.0, y + 8.0, 112.0, 62.0, "Head60", ink, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(4, 250.0, y + 74.0, 112.0, 26.0, "Bold20", ink, "Team " + I2S(team))
        call FF_EP_Text(4, 250.0, y + 100.0, 112.0, 24.0, "Body18", ink, FF_EP_TeamNote(team))
        set k = k + 1
    endloop
    call FF_EP_Box(4, 240.0, 796.0, 1440.0, 88.0, FF_FR_PANEL)
    call FF_EP_Box(4, 240.0, 892.0, 1440.0, 72.0, FF_FR_PANEL)
    call FF_EP_Text(4, 256.0, 892.0, 130.0, 72.0, "Bold20", FF_FR_WHITE, "Last items")
    set FF_EP_whoFace = FF_EP_Box(4, 240.0, 796.0, 88.0, 88.0, FF_FR_PANEL)
    set FF_EP_whoName = FF_EP_Text(4, 346.0, 804.0, 280.0, 34.0, "Bold24", FF_FR_WHITE, "")
    set FF_EP_whoLine = FF_EP_Text(4, 346.0, 842.0, 280.0, 28.0, "Body18", FF_FR_SOFT, "")
    set k = 0
    loop
        exitwhen k > 5
        set FF_EP_whoTop[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 802.0, 170.0, 26.0, "Body18", FF_FR_WHITE, "")
        set FF_EP_whoBig[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 826.0, 170.0, 30.0, "Bold24", FF_FR_LIME, "")
        set FF_EP_whoLow[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 854.0, 170.0, 26.0, "Body18", FF_FR_SOFT, "")
        call FF_EP_Box(4, 396.0 + 216.0 * k, 902.0, 52.0, 52.0, FF_FR_INK)
        set FF_EP_whoItem[k] = FF_EP_Box(4, 398.0 + 216.0 * k, 904.0, 48.0, 48.0, FF_FR_TRACK)
        set FF_EP_whoItemName[k] = FF_EP_Text(4, 456.0 + 216.0 * k, 900.0, 152.0, 56.0, "Body18", FF_FR_WHITE, "")
        set k = k + 1
    endloop
endfunction

// What a field of the table says.
function FF_EP_Cell takes integer slot, integer key returns string
    local integer n = FF_EV_Stat(slot, key)
    if key == 0 then
        if FF_ML_tier[FF_EV_troop[slot]] == 0 then
            return "Tier 0"
        endif
        return FF_ML_race[FF_EV_troop[slot]] + " " + I2S(FF_ML_tier[FF_EV_troop[slot]])
    elseif key == FF_ML_NET then
        if n < 0 then
            return "got " + FF_FR_Short(-n)
        elseif n > 0 then
            return "gave " + FF_FR_Short(n)
        endif
        return "0"
    elseif key == FF_ML_TECH or key == FF_ML_ITEMS or key == FF_ML_HILL then
        return FF_FR_Short(n)
    endif
    return I2S(n)
endfunction

// Whether nobody has more of something that is worth having.
function FF_EP_IsBest takes integer slot, integer key returns boolean
    return key != 0 and not FF_EV_FewIsGood(key) and FF_EV_Stat(slot, key) > 0 and FF_EV_Rank(slot, key) == 1
endfunction

function FF_EP_RowPanel takes integer slot, boolean chosen returns string
    if FF_EP_IsMe(slot) then
        return FF_FR_MINE2
    elseif chosen then
        return FF_FR_BUTTON
    elseif (slot - 1) / 3 + 1 == FF_EP_MyTeam() then
        return FF_FR_MINE
    endif
    return FF_FR_PANEL
endfunction

// How many medals of each kind a player won, for the ten numbers of the Teams page.
function FF_EP_MakeMedals takes integer slot, real y returns nothing
    local integer medal = 1
    local integer i
    local integer n
    loop
        exitwhen medal > 3
        set n = 0
        set i = 0
        loop
            exitwhen i > 9
            if FF_EP_Medal(slot, FF_EP_youKey[i]) == medal then
                set n = n + 1
            endif
            set i = i + 1
        endloop
        if n > 0 then
            call FF_EP_Text(4, 612.0 + 36.0 * medal, y, 14.0, 44.0, "Bold20", FF_FR_WHITE, I2S(n))
            call FF_EP_Box(4, 623.0 + 36.0 * medal, y + 11.0, 22.0, 22.0, FF_EP_MedalIcon(medal))
        endif
        set medal = medal + 1
    endloop
endfunction

// One player's row in the table.
function FF_EP_MakeRow takes integer slot, real y returns nothing
    local integer i = 0
    local integer key
    local string name = FF_EV_name[slot]
    local string text
    local string ink
    local string template
    local real w
    set FF_EP_row[FF_EP_rows] = FF_EP_Box(4, 364.0, y, 1316.0, 44.0, FF_EP_RowPanel(slot, false))
    set FF_EP_rowSlot[FF_EP_rows] = slot
    call FF_EP_Box(4, 364.0, y, 44.0, 44.0, FF_EP_HeroIcon(slot))
    call FF_EP_Box(4, 418.0, y + 6.0, 14.0, 14.0, FF_FR_Color(slot))
    if FF_EP_IsMe(slot) then
        set name = name + FF_FR_LIME + "  You"
    elseif FF_EV_left[slot] then
        set name = name + FF_FR_RED + "  left " + FF_FR_Clock(FF_EV_outAt[slot])
    endif
    call FF_EP_Text(4, 440.0, y + 1.0, 206.0, 24.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_Text(4, 418.0, y + 23.0, 228.0, 20.0, "Body18", FF_FR_SOFT, FF_EV_HeroLine(slot))
    loop
        exitwhen i > 11
        set key = FF_EP_tableKey[i]
        set text = FF_EP_Cell(slot, key)
        set ink = FF_FR_WHITE
        set template = "Body20"
        if FF_EP_IsBest(slot, key) then
            set w = 14.0 + 11.0 * StringLength(text)
            call FF_EP_Box(4, FF_EP_tableRight[i] - w + 7.0, y + 8.0, w, 28.0, FF_FR_BEST)
            set ink = FF_FR_DARK
            set template = "Bold20"
        elseif key != 0 and FF_EV_Stat(slot, key) == 0 then
            set ink = FF_FR_DIM
        endif
        call FF_EP_TextTo(4, FF_EP_tableRight[i] - 140.0, y, 140.0, 44.0, template, ink, text, TEXT_JUSTIFY_RIGHT)
        set i = i + 1
    endloop
    set FF_EP_rowButton[FF_EP_rows] = FF_EP_Press(4, 364.0, y, 1316.0, 44.0)
    call FF_EP_MakeMedals(slot, y)
    set FF_EP_rows = FF_EP_rows + 1
endfunction

// The rows of the team in lane `k`.
function FF_EP_MakeRows takes integer k returns nothing
    local integer j = 0
    local integer n = 0
    local integer slot
    if k >= FF_EV_teams then
        return
    endif
    loop
        exitwhen j > 2
        set slot = FF_EV_team[k] * 3 - 2 + j
        if FF_EV_here[slot] then
            call FF_EP_MakeRow(slot, 230.0 + 140.0 * k + 44.0 * n)
            set n = n + 1
        endif
        set j = j + 1
    endloop
endfunction

// Shows below the table what a player's hero carried last.
function FF_EP_ShowItems takes integer slot returns nothing
    local integer i = 0
    local integer id
    loop
        exitwhen i > 5
        set id = FF_EV_items[slot * 6 + i]
        if id != 0 then
            call BlzFrameSetTexture(FF_EP_whoItem[i], BlzGetAbilityIcon(id), 0, true)
            call FF_FR_Write(FF_EP_whoItemName[i], FF_FR_WHITE, GetObjectName(id))
        else
            call BlzFrameSetTexture(FF_EP_whoItem[i], FF_FR_TRACK, 0, true)
            call BlzFrameSetText(FF_EP_whoItemName[i], "")
        endif
        set i = i + 1
    endloop
endfunction

// Shows below the table what a player was best at, the six numbers with the best places among all players, and their items.
function FF_EP_ShowWho takes integer slot returns nothing
    local integer place = 1
    local integer n = 0
    local integer i
    local integer key
    set FF_EP_who = slot
    set i = 0
    loop
        exitwhen i >= FF_EP_rows
        call BlzFrameSetTexture(FF_EP_row[i], FF_EP_RowPanel(FF_EP_rowSlot[i], FF_EP_rowSlot[i] == slot), 0, true)
        set i = i + 1
    endloop
    if slot == 0 then
        return
    endif
    call BlzFrameSetTexture(FF_EP_whoFace, FF_EP_HeroIcon(slot), 0, true)
    call FF_FR_Write(FF_EP_whoName, FF_FR_WHITE, FF_EV_name[slot])
    call FF_FR_Write(FF_EP_whoLine, FF_FR_SOFT, "Best numbers, place of " + I2S(FF_EV_players))
    call FF_EP_ShowItems(slot)
    loop
        exitwhen place > 12 or n > 5
        set i = 0
        loop
            exitwhen i > 11 or n > 5
            set key = FF_EP_tableKey[i]
            if key != 0 and not FF_EV_FewIsGood(key) and FF_EV_Stat(slot, key) > 0 and FF_EV_Rank(slot, key) == place then
                call FF_FR_Write(FF_EP_whoTop[n], FF_FR_WHITE, FF_EP_statName[key])
                call FF_FR_Write(FF_EP_whoBig[n], FF_FR_LIME, FF_FR_Nth(place))
                call FF_FR_Write(FF_EP_whoLow[n], FF_FR_SOFT, FF_FR_Number(FF_EV_Stat(slot, key)))
                set n = n + 1
            endif
            set i = i + 1
        endloop
        set place = place + 1
    endloop
    loop
        exitwhen n > 5
        call BlzFrameSetText(FF_EP_whoTop[n], "")
        call BlzFrameSetText(FF_EP_whoBig[n], "")
        call BlzFrameSetText(FF_EP_whoLow[n], "")
        set n = n + 1
    endloop
endfunction

//===========================================================================
// Awards
//===========================================================================
// How far a player is ahead of another in a number, above 0 when they are. Of equals it is the one with more hero kills,
// then with fewer heroes lost.
function FF_EP_Ahead takes integer slot, integer other, integer key returns integer
    local integer ahead = FF_EV_Stat(slot, key) - FF_EV_Stat(other, key)
    if FF_EV_FewIsGood(key) then
        set ahead = -ahead
    endif
    if ahead == 0 then
        set ahead = FF_EV_Stat(slot, FF_ML_HKILLS) - FF_EV_Stat(other, FF_ML_HKILLS)
    endif
    if ahead == 0 then
        set ahead = FF_EV_Stat(other, FF_ML_HLOST) - FF_EV_Stat(slot, FF_ML_HLOST)
    endif
    return ahead
endfunction

// Whether a number of a player can win an award: some of it, or few losses of a hero who was there until the end.
function FF_EP_Counts takes integer slot, integer key returns boolean
    if FF_EV_FewIsGood(key) then
        return FF_EV_here[slot] and FF_EV_heroId[slot] != 0 and FF_EP_Stayed(slot)
    endif
    return FF_EV_here[slot] and FF_EV_Stat(slot, key) > 0
endfunction

// Who is the best in a number, 0 for nobody.
function FF_EP_BestAt takes integer key returns integer
    local integer slot = 1
    local integer best = 0
    loop
        exitwhen slot > 12
        if FF_EP_Counts(slot, key) then
            if best == 0 or FF_EP_Ahead(slot, best, key) > 0 then
                set best = slot
            endif
        endif
        set slot = slot + 1
    endloop
    return best
endfunction

function FF_EP_Award takes integer key returns nothing
    local integer slot = FF_EP_BestAt(key)
    if slot != 0 then
        set FF_EP_awardKey[FF_EP_awards] = key
        set FF_EP_awardSlot[FF_EP_awards] = slot
        set FF_EP_awards = FF_EP_awards + 1
    endif
endfunction

// Where the cards go: rows of three, four awards in two rows of two, every row in the middle.
function FF_EP_PlaceCards takes nothing returns nothing
    local integer i = 0
    local integer wide = 3
    local integer row
    local integer inRow
    local real y = 226.0
    if FF_EP_awards == 4 then
        set wide = 2
    elseif FF_EP_awards <= 3 then
        set y = 394.0
    endif
    loop
        exitwhen i >= FF_EP_awards
        set row = i / wide
        set inRow = IMinBJ(wide, FF_EP_awards - row * wide)
        set FF_EP_cardX[i] = 960.0 - (inRow * (FF_EP_CARD_W + 21.0) - 21.0) / 2.0 + ModuloInteger(i, wide) * (FF_EP_CARD_W + 21.0)
        set FF_EP_cardY[i] = y + row * (FF_EP_CARD_H + 16.0)
        set i = i + 1
    endloop
endfunction

// Gives the awards; one that nobody earned is left out.
function FF_EP_GiveAwards takes nothing returns nothing
    set FF_EP_awards = 0
    call FF_EP_Award(FF_ML_DENIED)
    call FF_EP_Award(FF_ML_TRANSMUTES)
    call FF_EP_Award(FF_ML_HLOST)
    call FF_EP_Award(FF_ML_SENT)
    call FF_EP_Award(FF_ML_HILL)
    call FF_EP_Award(FF_ML_HKILLS)
    call FF_EP_PlaceCards()
endfunction

// The card of an award: at the left its winner's hero stands on a ledge (FF_ES_MakeStars), at the right are the words.
function FF_EP_MakeCard takes integer i returns nothing
    local integer slot = FF_EP_awardSlot[i]
    local integer key = FF_EP_awardKey[i]
    local real x = FF_EP_cardX[i]
    local real y = FF_EP_cardY[i]
    local real right = x + FF_EP_CARD_HERO + 18.0
    local real w = FF_EP_CARD_W - FF_EP_CARD_HERO - 24.0
    local string panel = FF_FR_PANEL
    local string name = FF_EV_name[slot]
    local boolean mine = FF_EP_IsMe(slot)
    // the hill pays everybody in the team the same
    if key == FF_ML_HILL then
        set name = "Team " + I2S((slot - 1) / 3 + 1)
        set mine = (slot - 1) / 3 + 1 == FF_EP_MyTeam()
    endif
    if mine then
        set panel = FF_FR_MINE
        set name = name + " (you)"
        set FF_EP_mine = FF_EP_mine + 1
    endif
    call FF_EP_Box(5, x, y, 3.0, FF_EP_CARD_H, panel)
    call FF_EP_Box(5, x, y + FF_EP_CARD_H - 18.0, FF_EP_CARD_HERO, 18.0, panel)
    call FF_EP_Box(5, x + FF_EP_CARD_HERO, y, FF_EP_CARD_W - FF_EP_CARD_HERO, FF_EP_CARD_H, panel)
    call FF_EP_Box(5, x, y, FF_EP_CARD_W, 6.0, FF_FR_Color(slot))
    call FF_EP_Text(5, right, y + 22.0, w, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardTop[key])
    call FF_EP_Text(5, right, y + 56.0, w, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardLow[key])
    call FF_EP_Text(5, right, y + 104.0, w, 58.0, "Head54", FF_FR_SKY, FF_FR_Number(FF_EV_Stat(slot, key)))
    call FF_EP_Text(5, right, y + 164.0, w, 26.0, "Body18", FF_FR_WHITE, FF_EP_awardFor[key])
    call FF_EP_Text(5, right, y + 228.0, w, 28.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_Text(5, right, y + 256.0, w, 24.0, "Body18", FF_FR_SOFT, FF_EV_HeroName(slot))
endfunction

// The page's heading; how many awards this computer's player won is known once all cards are made.
function FF_EP_MakeAwards takes nothing returns nothing
    local string text = I2S(FF_EP_awards) + " awards"
    if FF_EP_awards == 1 then
        set text = "1 award"
    elseif FF_EP_awards == 0 then
        set text = "Nobody earned one this time"
    endif
    if FF_EP_mine > 0 and FF_EP_mine == FF_EP_awards then
        set text = text + ", all yours"
    elseif FF_EP_mine == 1 then
        set text = text + ", one of them is yours"
    elseif FF_EP_mine > 1 then
        set text = text + ", " + I2S(FF_EP_mine) + " of them are yours"
    endif
    call FF_EP_Text(5, 240.0, 110.0, 600.0, 70.0, "Head60", FF_FR_WHITE, "Awards")
    call FF_EP_Text(5, 244.0, 178.0, 800.0, 36.0, "Body24", FF_FR_WHITE, text)
    call FF_EP_TextTo(5, 1280.0, 112.0, 400.0, 36.0, "Body20", FF_FR_WHITE, FF_EV_mode + ", " + FF_FR_Clock(FF_EV_length), TEXT_JUSTIFY_RIGHT)
endfunction

//===========================================================================
// Building and showing
//===========================================================================
// Whose numbers this computer shows as "you": the player's own, for a watcher the first winner's.
function FF_EP_FindMe takes nothing returns nothing
    local integer slot = GetPlayerId(GetLocalPlayer()) + 1
    set FF_EP_watcher = slot > 12 or not FF_EV_here[slot]
    if FF_EP_watcher then
        set slot = FF_EV_team[0] * 3 - 2
        loop
            exitwhen FF_EV_here[slot] or slot >= FF_EV_team[0] * 3
            set slot = slot + 1
        endloop
    endif
    set FF_EP_me = slot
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
    call FF_EP_Box(2, -600.0, 0.0, 3120.0, 1080.0, FF_FR_INK)
    call FF_EP_Box(4, -600.0, 0.0, 3120.0, 1080.0, FF_FR_INK)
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
    call BlzFrameSetVisible(FF_EP_topBar, page > 1)
    call BlzFrameSetVisible(FF_EP_lowBar, page == 3 or page == 5)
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
