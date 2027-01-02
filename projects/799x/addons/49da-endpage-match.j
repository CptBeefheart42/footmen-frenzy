// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Match" of the end screen: every player's share of the
// gold value over the match as flowing bands in the players' colours, with the match's events on them, on the time line below
// and in a list; the mouse shows how everybody stood.

globals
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
endglobals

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
        call FF_EP_Box(FF_EP_MATCH, x, from, w, high - from + 0.4, flat)
    endif
    if deep >= 0.5 then
        if right > left then
            call FF_EP_Box(FF_EP_MATCH, x, high, w, deep, "war3mapImported\\ffdn" + slope + ".blp")
        else
            call FF_EP_Box(FF_EP_MATCH, x, high, w, deep, "war3mapImported\\ffup" + slope + ".blp")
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
        return who + ": T" + I2S(n) + " " + FF_ML_race[FF_ML_TroopOfBase(FF_EV_eventId[i])]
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
    call FF_EP_Box(FF_EP_MATCH, x, y, size, size, rim)
    call FF_EP_Box(FF_EP_MATCH, x + 2.0, y + 2.0, size - 4.0, size - 4.0, icon)
    if kind == FF_ML_FELL then
        call FF_EP_Box(FF_EP_MATCH, x + 2.0, y + 2.0, size - 4.0, size - 4.0, FF_FR_SHADE)
        call FF_EP_Box(FF_EP_MATCH, x + 0.14 * size, y + 0.14 * size, 0.72 * size, 0.72 * size, "war3mapImported\\ffskull.blp")
    elseif (kind == FF_ML_TIERED or kind == FF_ML_LEVELED) and size >= 26.0 then
        if kind == FF_ML_LEVELED then
            set w = 21.0
            set badge = FF_FR_LEVEL
        endif
        call FF_EP_Box(FF_EP_MATCH, x + size - w, y + size - 16.0, w, 16.0, badge)
        call FF_EP_TextTo(FF_EP_MATCH, x + size - w - 4.0, y + size - 18.0, w + 8.0, 20.0, "Bold18", FF_FR_WHITE, I2S(n), TEXT_JUSTIFY_CENTER)
    endif
endfunction

// The heading, and what the small pictures mean.
function FF_EP_MakeMatch takes nothing returns nothing
    call FF_EP_Text(FF_EP_MATCH, 240.0, 106.0, 900.0, 46.0, "Head36", FF_FR_WHITE, FF_EV_winner + " wins after " + FF_FR_Clock(FF_EV_length))
    call FF_EP_Text(FF_EP_MATCH, 240.0, 150.0, 720.0, 28.0, "Body20", FF_FR_SOFT, "Share of gold value: gold sent to allies, upgrades and kills")
    call FF_EP_Tile(1062.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNHumanBarracks.blp", FF_ML_TIERED, 2)
    call FF_EP_Text(FF_EP_MATCH, 1098.0, 150.0, 90.0, 28.0, "Body20", FF_FR_SOFT, "Base tier")
    call FF_EP_Tile(1192.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp", FF_ML_LEVELED, FF_ML_HERO_MARK)
    call FF_EP_Text(FF_EP_MATCH, 1228.0, 150.0, 120.0, 28.0, "Body20", FF_FR_SOFT, "Hero level 16")
    call FF_EP_Tile(1362.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNHumanBarracks.blp", FF_ML_FELL, 0)
    call FF_EP_Text(FF_EP_MATCH, 1398.0, 150.0, 90.0, 28.0, "Body20", FF_FR_SOFT, "Base died")
    call FF_EP_Tile(1496.0, 150.0, 28.0, FF_FR_TRACK, "war3mapImported\\ffdoor.blp", FF_ML_LEFT, 0)
    call FF_EP_Text(FF_EP_MATCH, 1532.0, 150.0, 40.0, 28.0, "Body20", FF_FR_SOFT, "Left")
    call FF_EP_Tile(1580.0, 150.0, 28.0, FF_FR_TRACK, "ReplaceableTextures\\CommandButtons\\BTNPenguin.blp", FF_ML_KEYITEM, 0)
    call FF_EP_Text(FF_EP_MATCH, 1616.0, 150.0, 70.0, 28.0, "Body20", FF_FR_SOFT, "Key item")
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
        call FF_EP_Box(FF_EP_MATCH, FF_EP_CHART_X - 9.0, top + 1.0, 4.0, low - top - 3.0, FF_FR_GREY)
        call FF_EP_Text(FF_EP_MATCH, 240.0, (top + low) / 2.0 - 30.0, 60.0, 36.0, "Head30", ink, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(FF_EP_MATCH, 240.0, (top + low) / 2.0 + 4.0, 60.0, 24.0, "Body18", ink, "Team " + I2S(team))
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
        call FF_EP_TextTo(FF_EP_MATCH, x - need, y - 14.0, 2.0 * need, 27.0, "Bold20", color, name, TEXT_JUSTIFY_CENTER)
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
    call FF_EP_Box(FF_EP_MATCH, FF_EP_CHART_X, FF_EP_LINE_Y - 1.0, FF_EP_CHART_W, 3.0, FF_FR_TRACK)
    loop
        exitwhen i > 4
        call FF_EP_TextTo(FF_EP_MATCH, FF_EP_CHART_X + FF_EP_CHART_W * i / 4.0 - 50.0, FF_EP_LINE_Y + 19.0, 100.0, 24.0, "Body18", FF_FR_SOFT, FF_FR_Clock(FF_EV_length * i / 4), TEXT_JUSTIFY_CENTER)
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
                call FF_EP_TextTo(FF_EP_MATCH, x - 6.0, y, 50.0, 26.0, "Body18", FF_FR_DIM, FF_FR_Clock(FF_EV_eventAt[i]), TEXT_JUSTIFY_RIGHT)
                call FF_EP_Tile(x + 52.0, y + 1.0, 24.0, rim, FF_EP_EventIcon(i), FF_EV_eventKind[i], 0)
                call FF_EP_Text(FF_EP_MATCH, x + 84.0, y, 276.0, 26.0, "Body18", FF_FR_WHITE, FF_EP_EventText(i))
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
    set FF_EP_tip = FF_EP_Box(FF_EP_MATCH, 0.0, 0.0, FF_EP_TIP_W, 100.0, FF_FR_BUTTON)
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
        set FF_EP_spot[i] = FF_EP_Box(FF_EP_MATCH, FF_EP_CHART_X + (i + 0.5) * w - 1.0, FF_EP_CHART_Y, 2.0, FF_EP_CHART_H, FF_FR_BEST)
        call FF_EP_Hover(FF_EP_MATCH, FF_EP_CHART_X + i * w, FF_EP_CHART_Y, w, FF_EP_CHART_H, FF_EP_spot[i])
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
