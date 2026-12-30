// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the pages of the end screen.
//
//   1 Winners  the scene on the hill of gold (49c-winners.j); this file adds nothing to it
//   2 Match    every player's share of the gold value, step by step, in the players' colours, with the match's moments
//   3 Teams    the four teams side by side, and the watching player's own numbers beside their rebuilt base
//   4 Stats    everybody's numbers in one table; a click on a player shows what they were best at
//   5 Awards   up to six awards on towers, on each the hero of the player who won it
//
// FF_EP_Build makes and fills the panels in small steps while the winners' scene runs, on every computer the same ones;
// every showing gets new ones (only debug mode shows the end screen more than once in a game).
// What a player sees depends on who they are (their own row, their own numbers) and on the page they are on, so texts,
// colours and visibility differ between computers. Nothing of the game itself is touched for one player only.

globals
    constant integer FF_EP_PAGES = 5
    // how long the match takes to play, and how long it stops at every moment
    constant real FF_EP_RUN = 7.0
    constant real FF_EP_HOLD = 0.6
    constant real FF_EP_CHART_X = 600.0
    constant real FF_EP_CHART_W = 1080.0
    constant real FF_EP_CHART_H = 468.0
    constant real FF_EP_GAP = 14.0
    // the slot this computer shows as "you"
    integer FF_EP_me = 0
    boolean FF_EP_watcher = false
    framehandle FF_EP_root = null
    framehandle array FF_EP_page
    framehandle FF_EP_label = null
    // every place to click, and the page it belongs to
    constant integer FF_EP_ON_BARS = 6
    constant integer FF_EP_BEFORE_LAST = 7
    constant integer FF_EP_ALWAYS = 8
    framehandle array FF_EP_button
    integer array FF_EP_buttonOn
    integer FF_EP_buttons = 0
    // the bars around the pages: the tabs, the button to the next page, the button to leave
    framehandle FF_EP_bars = null
    framehandle array FF_EP_tab
    framehandle array FF_EP_tabName
    framehandle array FF_EP_tabFill
    real array FF_EP_tabW
    string array FF_EP_title
    framehandle FF_EP_nextBox = null
    framehandle FF_EP_next = null
    framehandle FF_EP_nextName = null
    framehandle FF_EP_leaveBox = null
    framehandle FF_EP_leave = null
    framehandle FF_EP_leaveName = null
    framehandle FF_EP_info = null
    // Match
    framehandle FF_EP_nowBox = null
    framehandle FF_EP_nowIcon = null
    framehandle FF_EP_nowClock = null
    framehandle FF_EP_nowText = null
    framehandle FF_EP_nowMore = null
    framehandle FF_EP_replay = null
    framehandle FF_EP_replayName = null
    framehandle array FF_EP_lane
    framehandle array FF_EP_laneName
    framehandle array FF_EP_laneBig
    framehandle array FF_EP_laneNote
    framehandle array FF_EP_column
    framehandle array FF_EP_tile
    integer array FF_EP_tileAt
    integer FF_EP_tiles = 0
    framehandle array FF_EP_mark
    framehandle array FF_EP_markIcon
    framehandle array FF_EP_markFrame
    framehandle array FF_EP_markTime
    framehandle array FF_EP_markButton
    framehandle FF_EP_head = null
    framehandle FF_EP_past = null
    // where every player's band is in every step: its upper edge and height
    real array FF_EP_bandY
    real array FF_EP_bandH
    // what this computer's Match page shows now
    integer FF_EP_shown = -1
    integer FF_EP_moment = -2
    boolean FF_EP_done = false
    integer FF_EP_picked = -1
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
    framehandle array FF_EP_tower
    framehandle array FF_EP_curtain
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

// A place to click on a page, or on several (FF_EP_ON_BARS, FF_EP_BEFORE_LAST, FF_EP_ALWAYS).
function FF_EP_Press takes integer page, real x, real y, real w, real h returns framehandle
    local framehandle f = FF_FR_Button(x, y, w, h)
    call BlzFrameSetVisible(f, false)
    set FF_EP_button[FF_EP_buttons] = f
    set FF_EP_buttonOn[FF_EP_buttons] = page
    set FF_EP_buttons = FF_EP_buttons + 1
    return f
endfunction

// A dark box with a name on it to click. FF_EP_label is the name's text.
function FF_EP_Clicker takes framehandle parent, integer page, real x, real y, real w, real h returns framehandle
    call FF_FR_Box(parent, x, y, w, h, FF_FR_BUTTON)
    set FF_EP_label = FF_FR_Text(parent, x, y, w, h, "Bold20", TEXT_JUSTIFY_CENTER)
    return FF_EP_Press(page, x, y, w, h)
endfunction

// Whether a place to click is there on a page.
function FF_EP_Pressable takes integer i, integer page returns boolean
    local integer on = FF_EP_buttonOn[i]
    return on == page or on == FF_EP_ALWAYS or (on == FF_EP_ON_BARS and page > 1) or (on == FF_EP_BEFORE_LAST and page < FF_EP_PAGES)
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

//===========================================================================
// The bars
//===========================================================================
function FF_EP_MakeBars takes nothing returns nothing
    local integer i = 1
    local real x = 240.0
    set FF_EP_title[1] = "Winners"
    set FF_EP_title[2] = "Match"
    set FF_EP_title[3] = "Teams"
    set FF_EP_title[4] = "Stats"
    set FF_EP_title[5] = "Awards"
    set FF_EP_tabW[1] = 110.0
    set FF_EP_tabW[2] = 200.0
    set FF_EP_tabW[3] = 110.0
    set FF_EP_tabW[4] = 110.0
    set FF_EP_tabW[5] = 110.0
    set FF_EP_bars = FF_FR_Holder(FF_EP_root)
    call FF_FR_Box(FF_EP_bars, -600.0, 0.0, 3120.0, 104.0, FF_FR_INK)
    call FF_FR_Box(FF_EP_bars, -600.0, 896.0, 3120.0, 200.0, FF_FR_INK)
    loop
        exitwhen i > FF_EP_PAGES
        set FF_EP_tabName[i] = FF_FR_Text(FF_EP_bars, x, 24.0, FF_EP_tabW[i], 36.0, "Head24", TEXT_JUSTIFY_LEFT)
        call FF_FR_Box(FF_EP_bars, x, 72.0, FF_EP_tabW[i], 6.0, FF_FR_TRACK)
        set FF_EP_tabFill[i] = FF_FR_Box(FF_EP_bars, x, 72.0, FF_EP_tabW[i], 6.0, FF_FR_GREEN)
        set FF_EP_tab[i] = FF_EP_Press(FF_EP_ON_BARS, x - 8.0, 16.0, FF_EP_tabW[i] + 16.0, 68.0)
        set x = x + FF_EP_tabW[i] + 16.0
        set i = i + 1
    endloop
    set FF_EP_info = FF_FR_Text(FF_EP_bars, 1490.0, 28.0, 190.0, 48.0, "Body20", TEXT_JUSTIFY_RIGHT)
    set FF_EP_nextBox = FF_FR_Holder(FF_EP_root)
    set FF_EP_next = FF_EP_Clicker(FF_EP_nextBox, FF_EP_BEFORE_LAST, 1496.0, 26.0, 184.0, 52.0)
    set FF_EP_nextName = FF_EP_label
    set FF_EP_leaveBox = FF_FR_Holder(FF_EP_root)
    // not in the corner at the bottom: the game's hidden command buttons catch the mouse there
    set FF_EP_leave = FF_EP_Clicker(FF_EP_leaveBox, FF_EP_ALWAYS, 1296.0, 26.0, 184.0, 52.0)
    set FF_EP_leaveName = FF_EP_label
endfunction

// Draws how far this computer's show is: the tabs before `page` are full, its own one fills up by `part`.
function FF_EP_DrawTabs takes integer page, real part returns nothing
    local integer i = 1
    loop
        exitwhen i > FF_EP_PAGES
        if i == page then
            call FF_FR_Write(FF_EP_tabName[i], FF_FR_WHITE, FF_EP_title[i])
            call BlzFrameSetSize(FF_EP_tabFill[i], RMaxBJ(1.0, FF_EP_tabW[i] * part) / 1800.0, 6.0 / 1800.0)
        elseif i < page then
            call FF_FR_Write(FF_EP_tabName[i], FF_FR_SOFT, FF_EP_title[i])
            call BlzFrameSetSize(FF_EP_tabFill[i], FF_EP_tabW[i] / 1800.0, 6.0 / 1800.0)
        else
            call FF_FR_Write(FF_EP_tabName[i], FF_FR_DIM, FF_EP_title[i])
        endif
        call BlzFrameSetVisible(FF_EP_tabFill[i], i <= page)
        set i = i + 1
    endloop
endfunction

//===========================================================================
// Match
//===========================================================================
function FF_EP_MomentIcon takes integer kind returns string
    local string name = "HelmutPurple"
    if kind == FF_ML_FIRST then
        set name = "ArcaniteMelee"
    elseif kind == FF_ML_SPREED then
        set name = "BloodLust"
    elseif kind == FF_ML_KOTH then
        set name = "HumanCaptureFlag"
    elseif kind == FF_ML_TRANSMUTE then
        set name = "Transmute"
    elseif kind == FF_ML_LEFT then
        set name = "BootsOfSpeed"
    elseif kind == FF_ML_OUT then
        set name = "SelfDestruct"
    endif
    return "ReplaceableTextures\\CommandButtons\\BTN" + name + ".blp"
endfunction

// A moment wears the colour of the player who made it; a whole team's is plain.
function FF_EP_MomentColor takes integer i returns string
    if FF_EV_momentSlot[i] > 0 then
        return FF_FR_Color(FF_EV_momentSlot[i])
    endif
    return FF_FR_BEST
endfunction

function FF_EP_MakeMatch takes nothing returns nothing
    set FF_EP_nowBox = FF_EP_Box(2, 240.0, 124.0, 88.0, 88.0, FF_FR_BEST)
    set FF_EP_nowIcon = FF_EP_Box(2, 246.0, 130.0, 76.0, 76.0, FF_FR_INK)
    set FF_EP_nowClock = FF_EP_Text(2, 352.0, 120.0, 260.0, 92.0, "Head92", FF_FR_WHITE, "")
    set FF_EP_nowText = FF_EP_Text(2, 628.0, 124.0, 850.0, 46.0, "Head36", FF_FR_WHITE, "")
    set FF_EP_nowMore = FF_EP_Text(2, 628.0, 172.0, 850.0, 34.0, "Body22", FF_FR_SOFT, "")
    set FF_EP_replay = FF_EP_Clicker(FF_EP_page[2], 2, 1504.0, 140.0, 176.0, 56.0)
    set FF_EP_replayName = FF_EP_label
    call FF_EP_Box(2, 450.0, 232.0, 1230.0, FF_EP_CHART_H, FF_FR_PANEL)
    call FF_EP_Box(2, 240.0, 800.0, 1440.0, 80.0, FF_FR_PANEL)
    call FF_EP_Text(2, 264.0, 804.0, 480.0, 38.0, "Head26", FF_FR_WHITE, "Share of gold value")
    call FF_EP_Text(2, 264.0, 840.0, 560.0, 30.0, "Body18", FF_FR_SOFT, "Gold sent to allies, upgrades and kills count")
    call FF_EP_Box(2, 838.0, 829.0, 28.0, 22.0, FF_FR_INK)
    call FF_EP_TextTo(2, 838.0, 829.0, 28.0, 22.0, "Bold18", FF_FR_WHITE, "3", TEXT_JUSTIFY_CENTER)
    call FF_EP_Text(2, 876.0, 824.0, 160.0, 32.0, "Body20", FF_FR_WHITE, "Base tier reached")
    call FF_EP_Box(2, 1050.0, 829.0, 28.0, 22.0, FF_FR_BEST)
    call FF_EP_TextTo(2, 1050.0, 829.0, 28.0, 22.0, "Bold18", FF_FR_DARK, "16", TEXT_JUSTIFY_CENTER)
    call FF_EP_Text(2, 1088.0, 824.0, 140.0, 32.0, "Body20", FF_FR_WHITE, "Hero level 16")
    call FF_EP_Box(2, 1222.0, 828.0, 24.0, 24.0, "ReplaceableTextures\\CommandButtons\\BTNGuldanSkull.blp")
    call FF_EP_Text(2, 1256.0, 824.0, 150.0, 32.0, "Body20", FF_FR_WHITE, "Base destroyed")
    call FF_EP_TextTo(2, 1406.0, 824.0, 254.0, 32.0, "Body20", FF_FR_SOFT, "Click a symbol to jump there", TEXT_JUSTIFY_RIGHT)
endfunction

// How much of the picture's height the players share in a step: every further team that still plays costs a gap.
function FF_EP_Standing takes integer step returns integer
    local integer k = 0
    local integer n = 0
    local integer first
    loop
        exitwhen k >= FF_EV_teams
        set first = FF_EV_team[k] * 3 - 2
        if FF_EV_share[step * 13 + first] + FF_EV_share[step * 13 + first + 1] + FF_EV_share[step * 13 + first + 2] > 0.0 then
            set n = n + 1
        endif
        set k = k + 1
    endloop
    return n
endfunction

// Works out where the bands of one step are. Edges are rounded to whole points, so that no seams show between players.
function FF_EP_PlaceBands takes integer step returns nothing
    local integer k = 0
    local integer j
    local integer slot
    local real room = FF_EP_CHART_H - FF_EP_GAP * IMaxBJ(0, FF_EP_Standing(step) - 1)
    local real at = 0.0
    local real gaps = 0.0
    local real top
    local boolean any
    loop
        exitwhen k >= FF_EV_teams
        set j = 0
        set any = false
        loop
            exitwhen j > 2
            set slot = FF_EV_team[k] * 3 - 2 + j
            set top = R2I(at + 0.5)
            set at = at + room * FF_EV_share[step * 13 + slot]
            set FF_EP_bandY[step * 13 + slot] = 232.0 + gaps + top
            set FF_EP_bandH[step * 13 + slot] = R2I(at + 0.5) - top
            set any = any or FF_EV_share[step * 13 + slot] > 0.0
            set j = j + 1
        endloop
        if any then
            set gaps = gaps + FF_EP_GAP
        endif
        set k = k + 1
    endloop
endfunction

// Draws one step: a band per player, and a battlement on top of every team but the first.
function FF_EP_MakeStep takes integer step returns nothing
    local real w = FF_EP_CHART_W / FF_EV_COLUMNS
    local real x = FF_EP_CHART_X + step * w
    local integer k = 0
    local integer j
    local integer slot
    local integer at
    local boolean topped
    call FF_EP_PlaceBands(step)
    set FF_EP_column[step] = FF_FR_Holder(FF_EP_page[2])
    loop
        exitwhen k >= FF_EV_teams
        set j = 0
        set topped = k == 0
        loop
            exitwhen j > 2
            set slot = FF_EV_team[k] * 3 - 2 + j
            set at = step * 13 + slot
            if FF_EP_bandH[at] > 0.0 then
                call FF_FR_Box(FF_EP_column[step], x, FF_EP_bandY[at], w + 0.5, RMaxBJ(1.0, FF_EP_bandH[at] - 1.0), FF_FR_Color(slot))
                if not topped then
                    call FF_FR_Box(FF_EP_column[step], x, FF_EP_bandY[at] - 7.0, w / 2.0, 8.0, FF_FR_Color(slot))
                    set topped = true
                endif
            endif
            set j = j + 1
        endloop
        set k = k + 1
    endloop
    call BlzFrameSetVisible(FF_EP_column[step], false)
endfunction

// The players' names at the start of their bands, and the four fields that say how the teams stand.
function FF_EP_MakeLanes takes nothing returns nothing
    local integer k = 0
    local integer j
    local integer n
    local integer slot
    local integer team
    local real y
    local string color
    local string name
    loop
        exitwhen k >= FF_EV_teams
        set team = FF_EV_team[k]
        set y = 232.0 + 119.0 * k
        set FF_EP_lane[k] = FF_EP_Box(2, 240.0, y, 196.0, 110.0, FF_FR_PANEL)
        set FF_EP_laneName[k] = FF_EP_Text(2, 254.0, y + 8.0, 130.0, 28.0, "Bold20", FF_FR_WHITE, "")
        set FF_EP_laneBig[k] = FF_EP_Text(2, 254.0, y + 44.0, 120.0, 60.0, "Head52", FF_FR_WHITE, "")
        set FF_EP_laneNote[k] = FF_EP_TextTo(2, 312.0, y + 72.0, 112.0, 28.0, "Body18", FF_FR_WHITE, "", TEXT_JUSTIFY_RIGHT)
        set j = 0
        set n = 0
        loop
            exitwhen j > 2
            set slot = team * 3 - 2 + j
            if FF_EV_here[slot] then
                call FF_EP_Box(2, 382.0 + 15.0 * j, y + 16.0, 13.0, 13.0, FF_FR_Color(slot))
                if FF_EP_bandH[slot] > 0.0 then
                    call FF_EP_Box(2, 450.0, FF_EP_bandY[slot], 150.0, RMaxBJ(1.0, FF_EP_bandH[slot] - 1.0), FF_FR_Color(slot))
                    set color = FF_FR_WHITE
                    if FF_FR_DarkOn(slot) then
                        set color = FF_FR_DARK
                    endif
                    set name = FF_EV_name[slot]
                    if FF_EP_IsMe(slot) then
                        set name = name + " (you)"
                    endif
                    if FF_EP_bandH[slot] >= 18.0 then
                        call FF_EP_Text(2, 460.0, FF_EP_bandY[slot], 138.0, FF_EP_bandH[slot] - 1.0, "Bold18", color, name)
                    endif
                endif
            endif
            set j = j + 1
        endloop
        set k = k + 1
    endloop
endfunction

function FF_EP_TimeX takes integer second returns real
    return FF_EP_CHART_X + FF_EP_CHART_W * second / FF_EV_length
endfunction

function FF_EP_StepAt takes real second returns integer
    return IMinBJ(FF_EV_COLUMNS - 1, IMaxBJ(0, R2I(second * FF_EV_COLUMNS / FF_EV_length)))
endfunction

// The base tiers, hero levels and destroyed bases, in the middle of their player's band.
function FF_EP_MakeTiles takes nothing returns nothing
    local integer i = 0
    local integer at
    local integer step
    local real x
    local real y
    set FF_EP_tiles = 0
    loop
        exitwhen i >= FF_EV_marks
        set step = FF_EP_StepAt(FF_EV_markAt[i] - 1.0)
        if FF_EV_markWhat[i] == 0 then
            // the last step in which the player's band is still there
            loop
                exitwhen step == 0 or FF_EP_bandH[step * 13 + FF_EV_markSlot[i]] > 0.0
                set step = step - 1
            endloop
        endif
        set at = step * 13 + FF_EV_markSlot[i]
        if FF_EP_bandH[at] >= 14.0 then
            set x = FF_EP_CHART_X + (step + 0.5) * FF_EP_CHART_W / FF_EV_COLUMNS - 14.0
            set y = RMinBJ(FF_EP_bandY[at] + FF_EP_bandH[at] / 2.0 - 11.0, 674.0)
            set FF_EP_tile[FF_EP_tiles] = FF_FR_Holder(FF_EP_page[2])
            if FF_EV_markWhat[i] == 0 then
                call FF_FR_Box(FF_EP_tile[FF_EP_tiles], x + 1.0, y - 2.0, 26.0, 26.0, "ReplaceableTextures\\CommandButtons\\BTNGuldanSkull.blp")
            elseif FF_EV_markWhat[i] == FF_ML_HERO_MARK then
                call FF_FR_Box(FF_EP_tile[FF_EP_tiles], x, y, 28.0, 22.0, FF_FR_BEST)
                call FF_FR_Write(FF_FR_Text(FF_EP_tile[FF_EP_tiles], x, y, 28.0, 22.0, "Bold18", TEXT_JUSTIFY_CENTER), FF_FR_DARK, "16")
            else
                call FF_FR_Box(FF_EP_tile[FF_EP_tiles], x, y, 28.0, 22.0, FF_FR_INK)
                call FF_FR_Write(FF_FR_Text(FF_EP_tile[FF_EP_tiles], x, y, 28.0, 22.0, "Bold18", TEXT_JUSTIFY_CENTER), FF_FR_WHITE, I2S(FF_EV_markWhat[i]))
            endif
            call BlzFrameSetVisible(FF_EP_tile[FF_EP_tiles], false)
            set FF_EP_tileAt[FF_EP_tiles] = FF_EV_markAt[i]
            set FF_EP_tiles = FF_EP_tiles + 1
        endif
        set i = i + 1
    endloop
endfunction

// The time line below the picture with the moments on it.
function FF_EP_MakeMoments takes nothing returns nothing
    local integer i = 0
    local real x
    call FF_EP_Box(2, 600.0, 727.0, 1080.0, 4.0, FF_FR_BUTTON)
    set FF_EP_past = FF_EP_Box(2, 600.0, 727.0, 1.0, 4.0, FF_FR_BEST)
    set FF_EP_head = FF_EP_Box(2, 600.0, 226.0, 4.0, 505.0, FF_FR_BEST)
    loop
        exitwhen i >= FF_EV_moments
        set x = RMinBJ(FF_EP_TimeX(FF_EV_momentAt[i]) - 22.0, 1636.0)
        set FF_EP_markFrame[i] = FF_EP_Box(2, x - 4.0, 703.0, 52.0, 52.0, "ReplaceableTextures\\CameraMasks\\White_mask.blp")
        set FF_EP_mark[i] = FF_EP_Box(2, x, 707.0, 44.0, 44.0, FF_EP_MomentColor(i))
        set FF_EP_markIcon[i] = FF_EP_Box(2, x + 4.0, 711.0, 36.0, 36.0, FF_EP_MomentIcon(FF_EV_momentKind[i]))
        set FF_EP_markTime[i] = FF_EP_TextTo(2, x - 18.0, 757.0, 80.0, 26.0, "Body18", FF_FR_SOFT, FF_FR_Clock(FF_EV_momentAt[i]), TEXT_JUSTIFY_CENTER)
        set FF_EP_markButton[i] = FF_EP_Press(2, x - 4.0, 703.0, 52.0, 80.0)
        set i = i + 1
    endloop
endfunction

// How long the match plays before it stands still.
function FF_EP_MatchRun takes nothing returns real
    return FF_EP_RUN + FF_EP_HOLD * FF_EV_moments
endfunction

// The second of the match the page is at, `clock` seconds after it opened. It stops for a moment at every moment.
function FF_EP_MatchSecond takes real clock returns real
    local integer i = 0
    local real pace = FF_EV_length / FF_EP_RUN
    local real reached
    loop
        exitwhen i >= FF_EV_moments
        set reached = FF_EV_momentAt[i] / pace
        if clock < reached then
            return clock * pace
        elseif clock < reached + FF_EP_HOLD then
            return I2R(FF_EV_momentAt[i])
        endif
        set clock = clock - FF_EP_HOLD
        set i = i + 1
    endloop
    return RMinBJ(clock * pace, I2R(FF_EV_length))
endfunction

// The four fields on the left: the team's share now, or its place once it is out or has won.
function FF_EP_DrawLanes takes integer step, real second returns nothing
    local integer k = 0
    local integer team
    local integer first
    local boolean over
    local boolean won
    local string color
    local string name
    loop
        exitwhen k >= FF_EV_teams
        set team = FF_EV_team[k]
        set first = step * 13 + team * 3 - 2
        set won = FF_EV_place[team] == 1 and second >= FF_EV_length
        set over = won or FF_EV_TeamOutAt(team) <= second
        set color = FF_FR_WHITE
        set name = "Team " + I2S(team)
        if team == FF_EP_MyTeam() then
            set name = name + ", yours"
        endif
        if won then
            set color = FF_FR_DARK
            call BlzFrameSetTexture(FF_EP_lane[k], FF_FR_BEST, 0, true)
        elseif team == FF_EP_MyTeam() then
            call BlzFrameSetTexture(FF_EP_lane[k], FF_FR_MINE, 0, true)
        else
            call BlzFrameSetTexture(FF_EP_lane[k], FF_FR_PANEL, 0, true)
        endif
        call FF_FR_Write(FF_EP_laneName[k], color, name)
        if won then
            call FF_FR_Write(FF_EP_laneNote[k], color, "Won")
        elseif over then
            call FF_FR_Write(FF_EP_laneNote[k], FF_FR_RED, "Out " + FF_FR_Clock(FF_EV_TeamOutAt(team)))
        else
            call FF_FR_Write(FF_EP_laneNote[k], color, "")
        endif
        if over then
            call FF_FR_Write(FF_EP_laneBig[k], color, FF_FR_Nth(FF_EV_place[team]))
        else
            call FF_FR_Write(FF_EP_laneBig[k], color, I2S(R2I(100.0 * (FF_EV_share[first] + FF_EV_share[first + 1] + FF_EV_share[first + 2]) + 0.5)) + "%")
        endif
        set k = k + 1
    endloop
endfunction

// The heading: the last moment that was reached, or how the match began.
function FF_EP_DrawMoment takes integer moment returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_EV_moments
        call BlzFrameSetVisible(FF_EP_markFrame[i], i == moment)
        set i = i + 1
    endloop
    if moment < 0 then
        call BlzFrameSetTexture(FF_EP_nowBox, FF_FR_BUTTON, 0, true)
        call BlzFrameSetTexture(FF_EP_nowIcon, "ReplaceableTextures\\CommandButtons\\BTNFootman.blp", 0, true)
        call FF_FR_Write(FF_EP_nowText, FF_FR_WHITE, I2S(FF_EV_players) + " players, " + I2S(FF_EV_teams) + " teams")
        call FF_FR_Write(FF_EP_nowMore, FF_FR_SOFT, "The last team standing wins")
        return
    endif
    call BlzFrameSetTexture(FF_EP_nowBox, FF_EP_MomentColor(moment), 0, true)
    call BlzFrameSetTexture(FF_EP_nowIcon, FF_EP_MomentIcon(FF_EV_momentKind[moment]), 0, true)
    call FF_FR_Write(FF_EP_nowText, FF_FR_WHITE, FF_EV_momentText[moment])
    call FF_FR_Write(FF_EP_nowMore, FF_FR_SOFT, FF_EV_momentMore[moment])
endfunction

// Shows the match up to a second of it.
function FF_EP_DrawMatchAt takes real second returns nothing
    local integer step = FF_EP_StepAt(second)
    local integer moment = -1
    local integer i = 0
    local boolean seen
    local boolean done = second >= FF_EV_length
    local real x = RMinBJ(FF_EP_CHART_X + FF_EP_CHART_W * second / FF_EV_length, 1676.0)
    if step != FF_EP_shown or done != FF_EP_done then
        loop
            exitwhen i >= FF_EV_COLUMNS
            call BlzFrameSetVisible(FF_EP_column[i], i <= step)
            set i = i + 1
        endloop
        set FF_EP_shown = step
        set FF_EP_done = done
        call FF_EP_DrawLanes(step, second)
    endif
    set i = 0
    loop
        exitwhen i >= FF_EV_moments
        set seen = FF_EV_momentAt[i] <= second or FF_EP_picked >= 0
        call BlzFrameSetVisible(FF_EP_mark[i], seen)
        call BlzFrameSetVisible(FF_EP_markIcon[i], seen)
        call BlzFrameSetVisible(FF_EP_markTime[i], seen)
        call BlzFrameSetVisible(FF_EP_markButton[i], seen)
        if FF_EV_momentAt[i] <= second then
            set moment = i
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_EP_tiles
        call BlzFrameSetVisible(FF_EP_tile[i], FF_EP_tileAt[i] <= second)
        set i = i + 1
    endloop
    if moment != FF_EP_moment then
        set FF_EP_moment = moment
        call FF_EP_DrawMoment(moment)
    endif
    call FF_FR_Write(FF_EP_nowClock, FF_FR_WHITE, FF_FR_Clock(R2I(second)))
    call FF_FR_Put(FF_EP_head, x, 226.0, 4.0, 505.0)
    call BlzFrameSetSize(FF_EP_past, RMaxBJ(1.0, x - 600.0) / 1800.0, 4.0 / 1800.0)
endfunction

// Opens the Match page again from the start.
function FF_EP_ResetMatch takes nothing returns nothing
    set FF_EP_picked = -1
    set FF_EP_shown = -1
    set FF_EP_moment = -2
    set FF_EP_done = false
endfunction

// Shows the match as it stood at moment `i`.
function FF_EP_Pick takes integer i returns nothing
    call FF_EP_ResetMatch()
    set FF_EP_picked = i
endfunction

// Shows the Match page `clock` seconds after it opened, or at the moment that was picked.
function FF_EP_DrawMatch takes real clock returns nothing
    if FF_EP_picked >= 0 then
        call FF_EP_DrawMatchAt(I2R(FF_EV_momentAt[FF_EP_picked]))
    else
        call FF_EP_DrawMatchAt(FF_EP_MatchSecond(clock))
    endif
    if FF_EP_picked >= 0 or FF_EP_done then
        call FF_FR_Write(FF_EP_replayName, FF_FR_WHITE, "Play again")
    else
        call FF_FR_Write(FF_EP_replayName, FF_FR_WHITE, "To the end")
    endif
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
    call FF_EP_AwardWords(FF_ML_HLOST, "Hard", "to kill", "heroes lost, the fewest")
    call FF_EP_AwardWords(FF_ML_SENT, "Team", "bank", "gold sent to allies")
    call FF_EP_AwardWords(FF_ML_HILL, "King of", "the Hill", "gold from the hill")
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
    call FF_EP_Column(0, FF_ML_KILLS, 745.0)
    call FF_EP_Column(1, FF_ML_LOST, 820.0)
    call FF_EP_Column(2, FF_ML_HKILLS, 897.0)
    call FF_EP_Column(3, FF_ML_HLOST, 972.0)
    call FF_EP_Column(4, FF_ML_RAZED, 1062.0)
    call FF_EP_Column(5, 0, 1193.0)
    call FF_EP_Column(6, FF_ML_NET, 1309.0)
    call FF_EP_Column(7, FF_ML_TECH, 1392.0)
    call FF_EP_Column(8, FF_ML_ITEMS, 1466.0)
    call FF_EP_Column(9, FF_ML_TRANSMUTES, 1531.0)
    call FF_EP_Column(10, FF_ML_HILL, 1598.0)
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
            return "After gold sent back"
        endif
        return "After gold got back"
    endif
    return I2S((200 * FF_EV_Stat(slot, key) + all) / (2 * all)) + "% of the team"
endfunction

// The player's name below their hero, and ten numbers with the player's place among all.
function FF_EP_MakeYou takes nothing returns nothing
    local integer i = 0
    local integer key
    local integer n
    local integer place
    local real x
    local real y
    local boolean first
    local string who = "You"
    local string panel
    local string ink
    local string low
    local string text
    local string name
    if FF_EP_me == 0 then
        return
    endif
    if FF_EP_watcher then
        set who = FF_EV_name[FF_EP_me]
    endif
    call FF_EP_Box(3, 292.0, 800.0, 340.0, 84.0, FF_FR_INK)
    call FF_EP_Box(3, 292.0, 800.0, 340.0, 6.0, FF_FR_Color(FF_EP_me))
    call FF_EP_TextTo(3, 292.0, 810.0, 340.0, 38.0, "Bold30", FF_FR_WHITE, FF_EV_name[FF_EP_me], TEXT_JUSTIFY_CENTER)
    call FF_EP_TextTo(3, 292.0, 848.0, 340.0, 28.0, "Body20", FF_FR_SOFT, FF_EV_HeroLine(FF_EP_me), TEXT_JUSTIFY_CENTER)
    call FF_EP_Box(3, 724.0, 472.0, 956.0, 52.0, FF_FR_MINE)
    call FF_EP_Text(3, 744.0, 472.0, 340.0, 52.0, "Head30", FF_FR_WHITE, who)
    call FF_EP_TextTo(3, 1080.0, 472.0, 580.0, 52.0, "Body20", FF_FR_WHITE, "Place among all " + I2S(FF_EV_players) + " players, and part of the team", TEXT_JUSTIFY_RIGHT)
    loop
        exitwhen i > 9
        set key = FF_EP_youKey[i]
        set n = FF_EV_Stat(FF_EP_me, key)
        set place = FF_EV_Rank(FF_EP_me, key)
        set first = place == 1 and (n > 0 or FF_EV_FewIsGood(key))
        set x = 724.0 + 192.8 * ModuloInteger(i, 5)
        set y = 532.0 + 180.0 * (i / 5)
        set panel = FF_FR_PANEL
        set ink = FF_FR_WHITE
        set low = FF_FR_SOFT
        set text = FF_FR_Nth(place) + " of " + I2S(FF_EV_players)
        set name = FF_EP_statName[key]
        if key == FF_ML_NET and n < 0 then
            set name = "Gold from allies"
        endif
        if first then
            set panel = FF_FR_BEST
            set ink = FF_FR_DARK
            set low = FF_FR_DARK
            set text = "Best of all " + I2S(FF_EV_players)
        elseif n == 0 then
            // everybody without any shares that place
            set text = "None"
        endif
        call FF_EP_Box(3, x, y, 184.8, 172.0, panel)
        call FF_EP_Text(3, x + 16.0, y + 10.0, 166.0, 28.0, "Body20", ink, name)
        call FF_EP_Text(3, x + 16.0, y + 40.0, 166.0, 56.0, "Head46", ink, FF_FR_Number(IAbsBJ(n)))
        call FF_EP_Text(3, x + 16.0, y + 106.0, 166.0, 28.0, "Bold20", ink, text)
        call FF_EP_Text(3, x + 16.0, y + 134.0, 166.0, 26.0, "Body18", low, FF_EP_PartOf(FF_EP_me, key))
        set i = i + 1
    endloop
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
    call FF_EP_TextTo(4, 1100.0, 132.0, 400.0, 32.0, "Body20", FF_FR_WHITE, "Click a player to see their match", TEXT_JUSTIFY_RIGHT)
    call FF_EP_Box(4, 1524.0, 134.0, 156.0, 30.0, FF_FR_BEST)
    call FF_EP_TextTo(4, 1524.0, 134.0, 156.0, 30.0, "Bold20", FF_FR_DARK, "Best of all " + I2S(FF_EV_players), TEXT_JUSTIFY_CENTER)
    call FF_EP_Text(4, 448.0, 186.0, 160.0, 42.0, "Body18", FF_FR_SOFT, "Player")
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
        call FF_EP_Box(4, 240.0, y, 150.0, 132.0, panel)
        call FF_EP_Text(4, 254.0, y + 8.0, 132.0, 62.0, "Head60", ink, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(4, 254.0, y + 74.0, 132.0, 26.0, "Bold20", ink, "Team " + I2S(team))
        call FF_EP_Text(4, 254.0, y + 100.0, 132.0, 24.0, "Body18", ink, FF_EP_TeamNote(team))
        set k = k + 1
    endloop
    call FF_EP_Box(4, 240.0, 796.0, 1440.0, 88.0, FF_FR_PANEL)
    set FF_EP_whoFace = FF_EP_Box(4, 240.0, 796.0, 88.0, 88.0, FF_FR_PANEL)
    set FF_EP_whoName = FF_EP_Text(4, 346.0, 804.0, 280.0, 34.0, "Bold24", FF_FR_WHITE, "")
    set FF_EP_whoLine = FF_EP_Text(4, 346.0, 842.0, 280.0, 28.0, "Body18", FF_FR_SOFT, "")
    set k = 0
    loop
        exitwhen k > 5
        set FF_EP_whoTop[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 802.0, 170.0, 26.0, "Body18", FF_FR_WHITE, "")
        set FF_EP_whoBig[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 826.0, 170.0, 30.0, "Bold24", FF_FR_LIME, "")
        set FF_EP_whoLow[k] = FF_EP_Text(4, 640.0 + 173.0 * k, 854.0, 170.0, 26.0, "Body18", FF_FR_SOFT, "")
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

// One player's row in the table.
function FF_EP_MakeRow takes integer slot, real y returns nothing
    local integer i = 0
    local integer key
    local string name = FF_EV_name[slot]
    local string text
    local string ink
    local string template
    local real w
    set FF_EP_row[FF_EP_rows] = FF_EP_Box(4, 392.0, y, 1288.0, 44.0, FF_EP_RowPanel(slot, false))
    set FF_EP_rowSlot[FF_EP_rows] = slot
    call FF_EP_Box(4, 392.0, y, 44.0, 44.0, FF_EP_HeroIcon(slot))
    call FF_EP_Box(4, 448.0, y + 6.0, 14.0, 14.0, FF_FR_Color(slot))
    if FF_EP_IsMe(slot) then
        set name = name + FF_FR_LIME + "  You"
    elseif FF_EV_left[slot] then
        set name = name + FF_FR_RED + "  left " + FF_FR_Clock(FF_EV_outAt[slot])
    endif
    call FF_EP_Text(4, 470.0, y + 1.0, 212.0, 24.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_Text(4, 448.0, y + 23.0, 230.0, 20.0, "Body18", FF_FR_SOFT, FF_EV_HeroLine(slot))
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
    set FF_EP_rowButton[FF_EP_rows] = FF_EP_Press(4, 392.0, y, 1288.0, 44.0)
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

// Shows below the table what a player was best at: the six numbers with the best places among all players.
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
// Who has the most of a number (0: nobody has any). Of equals the one with more hero kills.
function FF_EP_MostOf takes integer key returns integer
    local integer slot = 1
    local integer best = 0
    loop
        exitwhen slot > 12
        if FF_EV_here[slot] and FF_EV_Stat(slot, key) > 0 then
            if best == 0 or FF_EV_Stat(slot, key) > FF_EV_Stat(best, key) or (FF_EV_Stat(slot, key) == FF_EV_Stat(best, key) and FF_EV_Stat(slot, FF_ML_HKILLS) > FF_EV_Stat(best, FF_ML_HKILLS)) then
                set best = slot
            endif
        endif
        set slot = slot + 1
    endloop
    return best
endfunction

// Who lost the fewest heroes, of those who had a hero and played at least half the match.
function FF_EP_Survivor takes nothing returns integer
    local integer slot = 1
    local integer best = 0
    loop
        exitwhen slot > 12
        if FF_EV_PlayedAt(slot, FF_EV_length / 2.0) and FF_EV_heroId[slot] != 0 then
            if best == 0 or FF_EV_Stat(slot, FF_ML_HLOST) < FF_EV_Stat(best, FF_ML_HLOST) or (FF_EV_Stat(slot, FF_ML_HLOST) == FF_EV_Stat(best, FF_ML_HLOST) and FF_EV_Stat(slot, FF_ML_HKILLS) > FF_EV_Stat(best, FF_ML_HKILLS)) then
                set best = slot
            endif
        endif
        set slot = slot + 1
    endloop
    return best
endfunction

function FF_EP_Award takes integer key, integer slot returns nothing
    if slot != 0 then
        set FF_EP_awardKey[FF_EP_awards] = key
        set FF_EP_awardSlot[FF_EP_awards] = slot
        set FF_EP_awards = FF_EP_awards + 1
    endif
endfunction

// Gives the awards; one that nobody earned is left out.
function FF_EP_GiveAwards takes nothing returns nothing
    set FF_EP_awards = 0
    call FF_EP_Award(FF_ML_DENIED, FF_EP_MostOf(FF_ML_DENIED))
    call FF_EP_Award(FF_ML_TRANSMUTES, FF_EP_MostOf(FF_ML_TRANSMUTES))
    call FF_EP_Award(FF_ML_HLOST, FF_EP_Survivor())
    call FF_EP_Award(FF_ML_SENT, FF_EP_MostOf(FF_ML_SENT))
    call FF_EP_Award(FF_ML_HILL, FF_EP_MostOf(FF_ML_HILL))
    call FF_EP_Award(FF_ML_HKILLS, FF_EP_MostOf(FF_ML_HKILLS))
endfunction

// Where the tower of award `i` ends at the top: every tower is a little higher than the one before.
function FF_EP_TowerTop takes integer i returns real
    return 632.0 - 30.0 * i
endfunction

function FF_EP_TowerText takes framehandle tower, real y, real h, string template, string color, string text returns nothing
    local framehandle f = FF_FR_Text(tower, 240.0, 0.0, 1.0, 1.0, template, TEXT_JUSTIFY_LEFT)
    call FF_FR_Into(f, tower, 16.0, y, 206.0, h)
    call FF_FR_Write(f, color, text)
    set f = null
endfunction

// A tower in its winner's colour with the award on it. Its parts hang on one frame, so that it can rise as a whole. The
// curtain hides the hero behind it until then.
function FF_EP_MakeTower takes integer i returns nothing
    local integer slot = FF_EP_awardSlot[i]
    local integer key = FF_EP_awardKey[i]
    local integer tooth = 0
    local framehandle tower = FF_FR_Holder(FF_EP_page[5])
    local string panel = FF_FR_PANEL
    local string name = FF_EV_name[slot]
    if FF_EP_IsMe(slot) then
        set panel = FF_FR_MINE
        set name = name + " (you)"
        set FF_EP_mine = FF_EP_mine + 1
    endif
    set FF_EP_tower[i] = tower
    loop
        exitwhen tooth > 4
        call FF_FR_Into(FF_FR_Box(tower, 0.0, 0.0, 1.0, 1.0, FF_FR_Color(slot)), tower, 48.0 * tooth, 0.0, 34.0, 18.0)
        set tooth = tooth + 1
    endloop
    call FF_FR_Into(FF_FR_Box(tower, 0.0, 0.0, 1.0, 1.0, FF_FR_Color(slot)), tower, 0.0, 17.0, 226.0, 15.0)
    call FF_FR_Into(FF_FR_Box(tower, 0.0, 0.0, 1.0, 1.0, panel), tower, 0.0, 32.0, 226.0, 600.0)
    call FF_EP_TowerText(tower, 44.0, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardTop[key])
    call FF_EP_TowerText(tower, 78.0, 36.0, "Head32", FF_FR_WHITE, FF_EP_awardLow[key])
    call FF_EP_TowerText(tower, 118.0, 58.0, "Head54", FF_FR_SKY, FF_FR_Number(FF_EV_Stat(slot, key)))
    call FF_EP_TowerText(tower, 176.0, 26.0, "Body18", FF_FR_WHITE, FF_EP_awardFor[key])
    call FF_EP_TowerText(tower, 206.0, 28.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_TowerText(tower, 232.0, 24.0, "Body18", FF_FR_SOFT, FF_EV_HeroName(slot))
    set FF_EP_curtain[i] = FF_EP_Box(5, 234.0 + 242.0 * i, 104.0, 243.0, 792.0, FF_FR_INK)
    set tower = null
endfunction

// The page's heading; how many awards this computer's player won is known once all towers are made.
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
    call FF_EP_Text(5, 240.0, 112.0, 800.0, 132.0, "Head132", FF_FR_WHITE, "Awards")
    call FF_EP_Text(5, 244.0, 240.0, 800.0, 36.0, "Body24", FF_FR_WHITE, text)
endfunction

// The towers rise one after the other.
function FF_EP_DrawAwards takes real clock returns nothing
    local integer i = 0
    local real t
    local real top
    loop
        exitwhen i >= FF_EP_awards
        set t = RMaxBJ(0.0, RMinBJ(1.0, (clock - 0.4 - 0.45 * i) / 0.5))
        set top = 900.0 - (900.0 - FF_EP_TowerTop(i)) * (1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t))
        call BlzFrameSetVisible(FF_EP_tower[i], t > 0.0)
        call BlzFrameSetVisible(FF_EP_curtain[i], t < 0.5)
        call FF_FR_Put(FF_EP_tower[i], 240.0 + 242.0 * i, top, 1.0, 1.0)
        set i = i + 1
    endloop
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
    call FF_EP_ResetMatch()
    set FF_EP_mine = 0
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
    local integer steps = FF_EV_COLUMNS
    if step == 0 then
        call FF_EP_MakePages()
        call FF_EP_MakeMatch()
    elseif step <= steps then
        call FF_EP_MakeStep(step - 1)
    elseif step == steps + 1 then
        call FF_EP_MakeLanes()
    elseif step == steps + 2 then
        call FF_EP_MakeTiles()
        call FF_EP_MakeMoments()
    elseif step == steps + 3 then
        call FF_EP_MakeTeams()
    elseif step == steps + 4 then
        call FF_EP_MakeYou()
    elseif step == steps + 5 then
        call FF_EP_MakeStats()
    elseif step <= steps + 9 then
        call FF_EP_MakeRows(step - steps - 6)
    elseif step == steps + 10 then
        call FF_EP_ShowWho(FF_EP_me)
    elseif step <= steps + 10 + FF_EP_awards then
        call FF_EP_MakeTower(step - steps - 11)
    else
        call FF_EP_MakeAwards()
        call FF_EP_MakeBars()
        return true
    endif
    return false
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
    call BlzFrameSetVisible(FF_EP_bars, page > 1)
    call BlzFrameSetVisible(FF_EP_nextBox, page < FF_EP_PAGES)
    if page < 4 then
        call FF_FR_Write(FF_EP_nextName, FF_FR_WHITE, "Skip to stats")
    else
        call FF_FR_Write(FF_EP_nextName, FF_FR_WHITE, "Awards")
    endif
    call FF_FR_Write(FF_EP_info, FF_FR_WHITE, "")
    if page == FF_EP_PAGES then
        call FF_FR_Write(FF_EP_info, FF_FR_WHITE, FF_EV_mode + ", " + FF_FR_Clock(FF_EV_length))
    elseif page == 2 then
        call FF_EP_ResetMatch()
    endif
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
