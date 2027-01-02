// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Stats" of the end screen: everybody's numbers in one table; a
// click on a player shows what they were best at and their last items.

globals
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
endglobals

function FF_EP_TableHead takes integer i, string top, string low returns nothing
    call FF_EP_TextTo(FF_EP_STATS, FF_EP_tableRight[i] - 120.0, 186.0, 120.0, 22.0, "Body18", FF_FR_SOFT, top, TEXT_JUSTIFY_RIGHT)
    call FF_EP_TextTo(FF_EP_STATS, FF_EP_tableRight[i] - 120.0, 206.0, 120.0, 22.0, "Body18", FF_FR_SOFT, low, TEXT_JUSTIFY_RIGHT)
endfunction

// The table's title, what its colour for the best means, and the names of its columns.
function FF_EP_MakeTableHead takes nothing returns nothing
    call FF_EP_Text(FF_EP_STATS, 240.0, 114.0, 760.0, 66.0, "Head54", FF_FR_WHITE, FF_EV_winner + " wins")
    call FF_EP_TextTo(FF_EP_STATS, 1100.0, 132.0, 400.0, 32.0, "Body20", FF_FR_WHITE, "Click a player for their best numbers", TEXT_JUSTIFY_RIGHT)
    call FF_EP_Box(FF_EP_STATS, 1524.0, 134.0, 156.0, 30.0, FF_FR_BEST)
    call FF_EP_TextTo(FF_EP_STATS, 1524.0, 134.0, 156.0, 30.0, "Bold20", FF_FR_DARK, "Best of all " + I2S(FF_EV_players), TEXT_JUSTIFY_CENTER)
    call FF_EP_Text(FF_EP_STATS, 418.0, 186.0, 160.0, 42.0, "Body18", FF_FR_SOFT, "Player")
    call FF_EP_Text(FF_EP_STATS, 648.0, 186.0, 100.0, 42.0, "Body18", FF_FR_SOFT, "Medals")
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
endfunction

// The panel left of a team's rows: its place, and when it was out.
function FF_EP_MakeTeamPanel takes integer team, real y returns nothing
    local string panel = FF_FR_RAISED
    local string ink = FF_FR_WHITE
    if FF_EV_place[team] == 1 then
        set panel = FF_FR_BEST
        set ink = FF_FR_DARK
    elseif team == FF_EP_MyTeam() then
        set panel = FF_FR_MINE
    endif
    call FF_EP_Box(FF_EP_STATS, 240.0, y, 122.0, 132.0, panel)
    call FF_EP_Text(FF_EP_STATS, 250.0, y + 8.0, 112.0, 62.0, "Head60", ink, FF_FR_Nth(FF_EV_place[team]))
    call FF_EP_Text(FF_EP_STATS, 250.0, y + 74.0, 112.0, 26.0, "Bold20", ink, "Team " + I2S(team))
    call FF_EP_Text(FF_EP_STATS, 250.0, y + 100.0, 112.0, 24.0, "Body18", ink, FF_EP_TeamNote(team))
endfunction

// Below the table: the clicked player's best numbers and last items, filled by FF_EP_ShowWho.
function FF_EP_MakeWho takes nothing returns nothing
    local integer k = 0
    call FF_EP_Box(FF_EP_STATS, 240.0, 796.0, 1440.0, 88.0, FF_FR_PANEL)
    call FF_EP_Box(FF_EP_STATS, 240.0, 892.0, 1440.0, 72.0, FF_FR_PANEL)
    call FF_EP_Text(FF_EP_STATS, 256.0, 892.0, 130.0, 72.0, "Bold20", FF_FR_WHITE, "Last items")
    set FF_EP_whoFace = FF_EP_Box(FF_EP_STATS, 240.0, 796.0, 88.0, 88.0, FF_FR_PANEL)
    set FF_EP_whoName = FF_EP_Text(FF_EP_STATS, 346.0, 804.0, 280.0, 34.0, "Bold24", FF_FR_WHITE, "")
    set FF_EP_whoLine = FF_EP_Text(FF_EP_STATS, 346.0, 842.0, 280.0, 28.0, "Body18", FF_FR_SOFT, "")
    loop
        exitwhen k > 5
        set FF_EP_whoTop[k] = FF_EP_Text(FF_EP_STATS, 640.0 + 173.0 * k, 802.0, 170.0, 26.0, "Body18", FF_FR_WHITE, "")
        set FF_EP_whoBig[k] = FF_EP_Text(FF_EP_STATS, 640.0 + 173.0 * k, 826.0, 170.0, 30.0, "Bold24", FF_FR_LIME, "")
        set FF_EP_whoLow[k] = FF_EP_Text(FF_EP_STATS, 640.0 + 173.0 * k, 854.0, 170.0, 26.0, "Body18", FF_FR_SOFT, "")
        call FF_EP_Box(FF_EP_STATS, 396.0 + 216.0 * k, 902.0, 52.0, 52.0, FF_FR_INK)
        set FF_EP_whoItem[k] = FF_EP_Box(FF_EP_STATS, 398.0 + 216.0 * k, 904.0, 48.0, 48.0, FF_FR_TRACK)
        set FF_EP_whoItemName[k] = FF_EP_Text(FF_EP_STATS, 456.0 + 216.0 * k, 900.0, 152.0, 56.0, "Body18", FF_FR_WHITE, "")
        set k = k + 1
    endloop
endfunction

function FF_EP_MakeStats takes nothing returns nothing
    local integer k = 0
    set FF_EP_rows = 0
    call FF_EP_MakeTableHead()
    loop
        exitwhen k >= FF_EV_teams
        call FF_EP_MakeTeamPanel(FF_EV_team[k], 230.0 + 140.0 * k)
        set k = k + 1
    endloop
    call FF_EP_MakeWho()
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
            call FF_EP_Text(FF_EP_STATS, 612.0 + 36.0 * medal, y, 14.0, 44.0, "Bold20", FF_FR_WHITE, I2S(n))
            call FF_EP_Box(FF_EP_STATS, 623.0 + 36.0 * medal, y + 11.0, 22.0, 22.0, FF_EP_MedalIcon(medal))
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
    set FF_EP_row[FF_EP_rows] = FF_EP_Box(FF_EP_STATS, 364.0, y, 1316.0, 44.0, FF_EP_RowPanel(slot, false))
    set FF_EP_rowSlot[FF_EP_rows] = slot
    call FF_EP_Box(FF_EP_STATS, 364.0, y, 44.0, 44.0, FF_EP_HeroIcon(slot))
    call FF_EP_Box(FF_EP_STATS, 418.0, y + 6.0, 14.0, 14.0, FF_FR_Color(slot))
    if FF_EP_IsMe(slot) then
        set name = name + FF_FR_LIME + "  You"
    elseif FF_EV_left[slot] then
        set name = name + FF_FR_RED + "  left " + FF_FR_Clock(FF_EV_outAt[slot])
    endif
    call FF_EP_Text(FF_EP_STATS, 440.0, y + 1.0, 206.0, 24.0, "Bold20", FF_FR_WHITE, name)
    call FF_EP_Text(FF_EP_STATS, 418.0, y + 23.0, 228.0, 20.0, "Body18", FF_FR_SOFT, FF_EV_HeroLine(slot))
    loop
        exitwhen i > 11
        set key = FF_EP_tableKey[i]
        set text = FF_EP_Cell(slot, key)
        set ink = FF_FR_WHITE
        set template = "Body20"
        if FF_EP_IsBest(slot, key) then
            set w = 14.0 + 11.0 * StringLength(text)
            call FF_EP_Box(FF_EP_STATS, FF_EP_tableRight[i] - w + 7.0, y + 8.0, w, 28.0, FF_FR_BEST)
            set ink = FF_FR_DARK
            set template = "Bold20"
        elseif key != 0 and FF_EV_Stat(slot, key) == 0 then
            set ink = FF_FR_DIM
        endif
        call FF_EP_TextTo(FF_EP_STATS, FF_EP_tableRight[i] - 140.0, y, 140.0, 44.0, template, ink, text, TEXT_JUSTIFY_RIGHT)
        set i = i + 1
    endloop
    set FF_EP_rowButton[FF_EP_rows] = FF_EP_Press(FF_EP_STATS, 364.0, y, 1316.0, 44.0)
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
