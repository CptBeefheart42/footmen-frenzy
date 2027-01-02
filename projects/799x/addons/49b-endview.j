// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the match as the end screen shows it.
//
// The pages (49d-endpages.j) read only what is here: who played, the order of the teams, every player's numbers, each
// player's share of the gold value over the match, the events, and the heroes' last items. FF_EV_FromLog fills it from the
// match log (46-matchlog.j) of a won game. In debug mode "-endscreen" fills it with a made-up match instead (FF_EV_Sample), in
// which the players of the running game keep their names, heroes and troops.

globals
    // into how many even parts the match is cut, and the gold value everybody starts with, so that the picture begins even
    constant integer FF_EV_PARTS = 36
    constant real FF_EV_START = 500.0
    integer FF_EV_length = 1
    string FF_EV_winner = ""
    string FF_EV_mode = ""
    // the players, by slot
    boolean array FF_EV_here
    string array FF_EV_name
    integer array FF_EV_heroId
    integer array FF_EV_troop
    integer array FF_EV_outAt
    boolean array FF_EV_left
    integer array FF_EV_stat
    integer FF_EV_players = 0
    // the teams from the first place to the last, and each team's place
    integer FF_EV_teams = 0
    integer array FF_EV_team
    integer array FF_EV_place
    // the points of the match the picture is drawn through: the ends of the even parts, and two for every moment somebody
    // stops playing, one before (FF_EV_pointEnds) and one after it
    integer FF_EV_points = 0
    integer array FF_EV_pointAt
    boolean array FF_EV_pointEnds
    // FF_EV_share[point * 13 + slot]: the player's part of the gold value of everybody who still played, 0 to 1
    real array FF_EV_share
    // the events in the order of the match, as in the match log
    integer FF_EV_events = 0
    integer array FF_EV_eventAt
    integer array FF_EV_eventKind
    integer array FF_EV_eventSlot
    integer array FF_EV_eventTeam
    integer array FF_EV_eventId
    integer array FF_EV_eventN
    // the heroes' last items, FF_EV_items[slot * 6 + place]
    integer array FF_EV_items
endglobals

function FF_EV_Stat takes integer slot, integer key returns integer
    return FF_EV_stat[slot * 16 + key]
endfunction

function FF_EV_TeamStat takes integer team, integer key returns integer
    return FF_EV_Stat(team * 3 - 2, key) + FF_EV_Stat(team * 3 - 1, key) + FF_EV_Stat(team * 3, key)
endfunction

// "MOUNTAIN KING" as "Mountain King".
function FF_EV_Calm takes string name returns string
    local string out = ""
    local integer i = 0
    local boolean start = true
    local string c
    loop
        exitwhen i >= StringLength(name)
        set c = SubString(name, i, i + 1)
        set out = out + StringCase(c, start)
        set start = c == " " or c == "-"
        set i = i + 1
    endloop
    return out
endfunction

function FF_EV_HeroName takes integer slot returns string
    if FF_EV_heroId[slot] == 0 then
        return "No hero"
    endif
    return FF_EV_Calm(GetObjectName(FF_EV_heroId[slot]))
endfunction

// "Mountain King, level 27"
function FF_EV_HeroLine takes integer slot returns string
    if FF_EV_Stat(slot, FF_ML_LEVEL) <= 0 then
        return FF_EV_HeroName(slot)
    endif
    return FF_EV_HeroName(slot) + ", level " + I2S(FF_EV_Stat(slot, FF_ML_LEVEL))
endfunction

// Whether few of something are good: units and heroes lost.
function FF_EV_FewIsGood takes integer key returns boolean
    return key == FF_ML_LOST or key == FF_ML_HLOST
endfunction

// A player's place among all players in one number; equal numbers share a place.
function FF_EV_Rank takes integer slot, integer key returns integer
    local integer other = 1
    local integer place = 1
    loop
        exitwhen other > 12
        if FF_EV_here[other] then
            if FF_EV_FewIsGood(key) and FF_EV_Stat(other, key) < FF_EV_Stat(slot, key) then
                set place = place + 1
            elseif not FF_EV_FewIsGood(key) and FF_EV_Stat(other, key) > FF_EV_Stat(slot, key) then
                set place = place + 1
            endif
        endif
        set other = other + 1
    endloop
    return place
endfunction

function FF_EV_TeamHere takes integer team returns boolean
    return FF_EV_here[team * 3 - 2] or FF_EV_here[team * 3 - 1] or FF_EV_here[team * 3]
endfunction

// When a team's last player stopped playing; a team that never did counts as playing on.
function FF_EV_TeamOutAt takes integer team returns integer
    local integer slot = team * 3 - 2
    local integer last = 0
    loop
        exitwhen slot > team * 3
        if FF_EV_here[slot] then
            if FF_EV_outAt[slot] == 0 then
                return FF_EV_length + 1
            endif
            set last = IMaxBJ(last, FF_EV_outAt[slot])
        endif
        set slot = slot + 1
    endloop
    return last
endfunction

// Lines the teams up: the winner (in 6v6 with the partner team), then whoever played longest.
function FF_EV_OrderTeams takes integer winner returns nothing
    local integer team = 1
    local integer i
    local integer partner = 0
    set FF_EV_teams = 0
    if udg_mode_6v6 then
        set partner = 5 - winner
    endif
    loop
        exitwhen team > 4
        set FF_EV_place[team] = 0
        if FF_EV_TeamHere(team) then
            set i = FF_EV_teams
            loop
                exitwhen i == 0
                exitwhen FF_EV_team[i - 1] == winner
                exitwhen team != winner and FF_EV_team[i - 1] == partner
                exitwhen team != winner and team != partner and FF_EV_TeamOutAt(FF_EV_team[i - 1]) >= FF_EV_TeamOutAt(team)
                set FF_EV_team[i] = FF_EV_team[i - 1]
                set i = i - 1
            endloop
            set FF_EV_team[i] = team
            set FF_EV_teams = FF_EV_teams + 1
        endif
        set team = team + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_EV_teams
        set FF_EV_place[FF_EV_team[i]] = i + 1
        if partner != 0 then
            set FF_EV_place[FF_EV_team[i]] = 2
            if FF_EV_team[i] == winner or FF_EV_team[i] == partner then
                set FF_EV_place[FF_EV_team[i]] = 1
            endif
        endif
        set i = i + 1
    endloop
endfunction

//===========================================================================
// The points
//===========================================================================
function FF_EV_AddPoint takes integer second, boolean ends returns nothing
    set FF_EV_pointAt[FF_EV_points] = second
    set FF_EV_pointEnds[FF_EV_points] = ends
    set FF_EV_points = FF_EV_points + 1
endfunction

// The next second after this one in which somebody stops playing; the match's length when nobody does.
function FF_EV_NextOut takes integer second returns integer
    local integer slot = 1
    local integer found = FF_EV_length
    loop
        exitwhen slot > 12
        if FF_EV_here[slot] and FF_EV_outAt[slot] > second then
            set found = IMinBJ(found, FF_EV_outAt[slot])
        endif
        set slot = slot + 1
    endloop
    return found
endfunction

function FF_EV_PlacePoints takes nothing returns nothing
    local integer i = 0
    local integer second
    local integer out = FF_EV_NextOut(0)
    set FF_EV_points = 0
    loop
        exitwhen i > FF_EV_PARTS
        set second = i * FF_EV_length / FF_EV_PARTS
        loop
            exitwhen out > second or out >= FF_EV_length
            call FF_EV_AddPoint(out, true)
            call FF_EV_AddPoint(out, false)
            set out = FF_EV_NextOut(out)
        endloop
        call FF_EV_AddPoint(second, i == FF_EV_PARTS)
        set i = i + 1
    endloop
endfunction

// Whether a player still played at a point.
function FF_EV_PlayedAt takes integer slot, integer point returns boolean
    if not FF_EV_here[slot] then
        return false
    endif
    return FF_EV_outAt[slot] == 0 or FF_EV_outAt[slot] > FF_EV_pointAt[point] or (FF_EV_pointEnds[point] and FF_EV_outAt[slot] == FF_EV_pointAt[point])
endfunction

// Turns the gold values at one point into shares.
function FF_EV_Share takes integer point returns nothing
    local integer slot = 1
    local real sum = 0.0
    loop
        exitwhen slot > 12
        set sum = sum + FF_EV_share[point * 13 + slot]
        set slot = slot + 1
    endloop
    set slot = 1
    loop
        exitwhen slot > 12 or sum <= 0.0
        set FF_EV_share[point * 13 + slot] = FF_EV_share[point * 13 + slot] / sum
        set slot = slot + 1
    endloop
endfunction

//===========================================================================
// The events
//===========================================================================
// Adds an event at its place in the order of time.
function FF_EV_AddEvent takes integer at, integer kind, integer slot, integer team, integer id, integer n returns nothing
    local integer i = FF_EV_events
    loop
        exitwhen i == 0
        exitwhen FF_EV_eventAt[i - 1] <= at
        set FF_EV_eventAt[i] = FF_EV_eventAt[i - 1]
        set FF_EV_eventKind[i] = FF_EV_eventKind[i - 1]
        set FF_EV_eventSlot[i] = FF_EV_eventSlot[i - 1]
        set FF_EV_eventTeam[i] = FF_EV_eventTeam[i - 1]
        set FF_EV_eventId[i] = FF_EV_eventId[i - 1]
        set FF_EV_eventN[i] = FF_EV_eventN[i - 1]
        set i = i - 1
    endloop
    set FF_EV_eventAt[i] = at
    set FF_EV_eventKind[i] = kind
    set FF_EV_eventSlot[i] = slot
    set FF_EV_eventTeam[i] = team
    set FF_EV_eventId[i] = id
    set FF_EV_eventN[i] = n
    set FF_EV_events = FF_EV_events + 1
endfunction

function FF_EV_CountPlayers takes nothing returns nothing
    local integer slot = 1
    set FF_EV_players = 0
    loop
        exitwhen slot > 12
        if FF_EV_here[slot] then
            set FF_EV_players = FF_EV_players + 1
        endif
        set slot = slot + 1
    endloop
endfunction

// What the game was played as.
function FF_EV_ModeName takes nothing returns string
    if udg_mode_6v6 then
        return "6v6"
    elseif udg_mode_inhouse then
        return "Inhouse mode"
    elseif udg_mode_pub then
        return "Public mode"
    endif
    return "Match length"
endfunction

//===========================================================================
// From the match log
//===========================================================================
function FF_EV_ReadPlayers takes nothing returns nothing
    local integer slot = 1
    local integer key
    loop
        exitwhen slot > 12
        set FF_EV_here[slot] = FF_gr_participant[slot]
        set FF_EV_name[slot] = FF_ML_Name(slot)
        set FF_EV_heroId[slot] = FF_WN_heroId[slot]
        set FF_EV_troop[slot] = FF_WN_troop[slot]
        set FF_EV_outAt[slot] = FF_ML_outAt[slot]
        set FF_EV_left[slot] = FF_ML_left[slot]
        set key = 1
        loop
            exitwhen key > 14
            set FF_EV_stat[slot * 16 + key] = FF_ML_stat[slot * 16 + key]
            set key = key + 1
        endloop
        set key = 0
        loop
            exitwhen key > 5
            set FF_EV_items[slot * 6 + key] = FF_ML_items[slot * 6 + key]
            set key = key + 1
        endloop
        set slot = slot + 1
    endloop
endfunction

// A player's gold value in the log at a second, between sample `i` and the next one. Nobody's falls to the 0 the log has for
// players who are out.
function FF_EV_LoggedAt takes integer slot, integer i, integer second returns real
    local real before = 0.0
    local integer from = 0
    if i >= 0 then
        set before = FF_ML_value[i * 13 + slot]
        set from = FF_ML_sampleAt[i]
    endif
    if i + 1 >= FF_ML_samples or (FF_EV_outAt[slot] > 0 and FF_EV_outAt[slot] <= FF_ML_sampleAt[i + 1]) then
        return before
    endif
    return before + (FF_ML_value[(i + 1) * 13 + slot] - before) * (second - from) / IMaxBJ(1, FF_ML_sampleAt[i + 1] - from)
endfunction

// Every player's share at every point, from the log's samples around it.
function FF_EV_ReadShares takes nothing returns nothing
    local integer point = 0
    local integer sample = -1
    local integer slot
    loop
        exitwhen point >= FF_EV_points
        loop
            exitwhen sample + 1 >= FF_ML_samples or FF_ML_sampleAt[sample + 1] > FF_EV_pointAt[point]
            set sample = sample + 1
        endloop
        set slot = 1
        loop
            exitwhen slot > 12
            set FF_EV_share[point * 13 + slot] = 0.0
            if FF_EV_PlayedAt(slot, point) then
                set FF_EV_share[point * 13 + slot] = FF_EV_START + FF_EV_LoggedAt(slot, sample, FF_EV_pointAt[point])
            endif
            set slot = slot + 1
        endloop
        call FF_EV_Share(point)
        set point = point + 1
    endloop
endfunction

function FF_EV_ReadEvents takes nothing returns nothing
    local integer i = 0
    set FF_EV_events = 0
    loop
        exitwhen i >= FF_ML_events
        call FF_EV_AddEvent(FF_ML_eventAt[i], FF_ML_eventKind[i], FF_ML_eventSlot[i], FF_ML_eventTeam[i], FF_ML_eventId[i], FF_ML_eventN[i])
        set i = i + 1
    endloop
endfunction

// Fills the view from the closed match log; `team` won the game.
function FF_EV_FromLog takes integer team, string winner returns nothing
    set FF_EV_length = FF_ML_length
    set FF_EV_winner = winner
    set FF_EV_mode = FF_EV_ModeName()
    call FF_EV_ReadPlayers()
    call FF_EV_CountPlayers()
    call FF_EV_OrderTeams(team)
    call FF_EV_PlacePoints()
    call FF_EV_ReadShares()
    call FF_EV_ReadEvents()
endfunction

//===========================================================================
// A made-up match for debug mode
//===========================================================================
// The slot of player `i` of the made-up match (0 to 11, the winners first) when `team` wins.
function FF_EV_SampleSlot takes integer i returns integer
    return FF_EV_team[i / 3] * 3 - 2 + ModuloInteger(i, 3)
endfunction

// The items a player's hero carries in the running game, or made-up ones when it has none.
function FF_EV_SampleItems takes integer slot, integer i returns nothing
    local integer place = 0
    local integer found = 0
    loop
        exitwhen place > 5
        set FF_EV_items[slot * 6 + place] = FF_ML_items[slot * 6 + place]
        set found = found + FF_ML_items[slot * 6 + place]
        set place = place + 1
    endloop
    if found != 0 then
        return
    endif
    set FF_EV_items[slot * 6] = 'I003'
    set FF_EV_items[slot * 6 + 1] = 'I006'
    if i < 9 then
        set FF_EV_items[slot * 6 + 2] = 'I00M'
        set FF_EV_items[slot * 6 + 3] = 'ankh'
    endif
    if i < 6 then
        set FF_EV_items[slot * 6 + 4] = 'I033'
    endif
    if i == 1 then
        set FF_EV_items[slot * 6 + 5] = 'I01Z'
    endif
endfunction

function FF_EV_Sample1 takes integer i, string name, integer troop, integer outAt, integer level returns nothing
    local integer slot = FF_EV_SampleSlot(i)
    set FF_EV_here[slot] = true
    set FF_EV_name[slot] = name
    set FF_EV_troop[slot] = troop
    if FF_gr_participant[slot] then
        set FF_EV_name[slot] = FF_ML_Name(slot)
        if FF_WN_troop[slot] != 0 then
            set FF_EV_troop[slot] = FF_WN_troop[slot]
        endif
    endif
    set FF_EV_heroId[slot] = FF_WN_heroId[slot]
    call FF_EV_SampleItems(slot, i)
    set FF_EV_outAt[slot] = outAt
    set FF_EV_left[slot] = i == 11
    set FF_EV_stat[slot * 16 + FF_ML_LEVEL] = level
endfunction

function FF_EV_Sample2 takes integer i, integer kills, integer lost, integer heroKills, integer heroLost, integer razed, integer denied returns nothing
    local integer at = FF_EV_SampleSlot(i) * 16
    set FF_EV_stat[at + FF_ML_KILLS] = kills
    set FF_EV_stat[at + FF_ML_LOST] = lost
    set FF_EV_stat[at + FF_ML_HKILLS] = heroKills
    set FF_EV_stat[at + FF_ML_HLOST] = heroLost
    set FF_EV_stat[at + FF_ML_RAZED] = razed
    set FF_EV_stat[at + FF_ML_DENIED] = denied
endfunction

function FF_EV_Sample3 takes integer i, integer net, integer tech, integer items, integer transmutes, integer hill, integer sent returns nothing
    local integer at = FF_EV_SampleSlot(i) * 16
    set FF_EV_stat[at + FF_ML_NET] = net
    set FF_EV_stat[at + FF_ML_TECH] = tech
    set FF_EV_stat[at + FF_ML_ITEMS] = items
    set FF_EV_stat[at + FF_ML_TRANSMUTES] = transmutes
    set FF_EV_stat[at + FF_ML_HILL] = hill
    set FF_EV_stat[at + FF_ML_SENT] = sent
endfunction

function FF_EV_SamplePlayers takes nothing returns nothing
    call FF_EV_Sample1(0, "Hopscotch", 1, 0, 22)
    call FF_EV_Sample2(0, 497, 361, 8, 5, 3, 18)
    call FF_EV_Sample3(0, 7400, 14600, 9100, 0, 3100, 9800)
    call FF_EV_Sample1(1, "Pinkerton", 7, 0, 27)
    call FF_EV_Sample2(1, 703, 398, 23, 7, 5, 26)
    call FF_EV_Sample3(1, -11700, 16900, 27500, 0, 2600, 1200)
    call FF_EV_Sample1(2, "Ashtray", 4, 0, 23)
    call FF_EV_Sample2(2, 455, 340, 15, 6, 2, 33)
    call FF_EV_Sample3(2, 4300, 12300, 13800, 0, 2250, 7600)
    call FF_EV_Sample1(3, "Saltlick", 24, 2478, 21)
    call FF_EV_Sample2(3, 412, 455, 9, 11, 2, 14)
    call FF_EV_Sample3(3, -2200, 11200, 8900, 0, 1150, 0)
    call FF_EV_Sample1(4, "Moonpie", 7, 2360, 24)
    call FF_EV_Sample2(4, 538, 470, 14, 8, 3, 22)
    call FF_EV_Sample3(4, -5400, 13400, 21600, 0, 1400, 0)
    call FF_EV_Sample1(5, "Tealdeer", 15, 2478, 19)
    call FF_EV_Sample2(5, 366, 402, 11, 13, 1, 41)
    call FF_EV_Sample3(5, 7600, 5250, 14300, 0, 1700, 7600)
    call FF_EV_Sample1(6, "Grimjaw", 19, 1985, 16)
    call FF_EV_Sample2(6, 288, 391, 7, 12, 0, 9)
    call FF_EV_Sample3(6, -500, 6100, 7200, 0, 600, 0)
    call FF_EV_Sample1(7, "Butterknife", 14, 1760, 17)
    call FF_EV_Sample2(7, 301, 377, 5, 9, 1, 12)
    call FF_EV_Sample3(7, 4300, 5900, 4400, 19, 350, 4300)
    call FF_EV_Sample1(8, "Old Gregor", 24, 1902, 18)
    call FF_EV_Sample2(8, 344, 398, 10, 14, 1, 7)
    call FF_EV_Sample3(8, -3800, 10800, 9700, 0, 450, 0)
    call FF_EV_Sample1(9, "Bluetooth", 16, 1480, 12)
    call FF_EV_Sample2(9, 176, 287, 3, 10, 0, 5)
    call FF_EV_Sample3(9, 700, 2400, 3100, 0, 200, 700)
    call FF_EV_Sample1(10, "Mossbeard", 15, 1390, 14)
    call FF_EV_Sample2(10, 231, 305, 6, 9, 0, 11)
    call FF_EV_Sample3(10, -1400, 5200, 4900, 0, 250, 0)
    call FF_EV_Sample1(11, "Brownie", 18, 1312, 11)
    call FF_EV_Sample2(11, 149, 276, 2, 9, 0, 3)
    call FF_EV_Sample3(11, 700, 2200, 1800, 0, 100, 700)
endfunction

// The gold values grow with the match, each player's in an own way and not evenly.
function FF_EV_SampleShares takes nothing returns nothing
    local integer point = 0
    local integer slot
    local real part
    local real worth
    loop
        exitwhen point >= FF_EV_points
        set part = I2R(FF_EV_pointAt[point]) / FF_EV_length
        set slot = 1
        loop
            exitwhen slot > 12
            set FF_EV_share[point * 13 + slot] = 0.0
            if FF_EV_PlayedAt(slot, point) then
                set worth = IMaxBJ(0, FF_EV_Stat(slot, FF_ML_NET)) + FF_EV_Stat(slot, FF_ML_TECH) + 55.0 * FF_EV_Stat(slot, FF_ML_KILLS) + FF_ML_HERO_WORTH * FF_EV_Stat(slot, FF_ML_HKILLS)
                set FF_EV_share[point * 13 + slot] = 2.0 * FF_EV_START + worth * Pow(part, 1.0 + 0.12 * ModuloInteger(slot * 5, 7)) * (1.0 + 0.3 * Sin(part * (9.0 + ModuloInteger(slot * 3, 5)) + slot))
            endif
            set slot = slot + 1
        endloop
        call FF_EV_Share(point)
        set point = point + 1
    endloop
endfunction

function FF_EV_PlayerEvent takes integer at, integer kind, integer slot, integer id, integer n returns nothing
    call FF_EV_AddEvent(at, kind, slot, (slot - 1) / 3 + 1, id, n)
endfunction

// A player's base tiers up to the one of their troop, their hero's level 16, and the end of their base.
function FF_EV_SampleCareer takes integer slot returns nothing
    local integer base = FF_ML_BaseOf(FF_EV_troop[slot])
    local integer tier = 1
    local integer at = 230 + 37 * ModuloInteger(slot * 5, 11)
    local integer ending = FF_EV_length
    if FF_EV_outAt[slot] > 0 then
        set ending = FF_EV_outAt[slot]
        call FF_EV_PlayerEvent(ending, FF_ML_FELL, slot, base, 0)
    endif
    loop
        exitwhen tier > FF_ML_tier[FF_EV_troop[slot]] or at >= ending
        call FF_EV_PlayerEvent(at, FF_ML_TIERED, slot, FF_ML_BaseOf(FF_ML_TroopAt(FF_ML_race[FF_EV_troop[slot]], tier)), tier)
        set at = at + 330 + 29 * ModuloInteger(slot * 7, 9)
        set tier = tier + 1
    endloop
    set at = 1380 + 41 * ModuloInteger(slot * 4, 11)
    if FF_EV_Stat(slot, FF_ML_LEVEL) >= FF_ML_HERO_MARK and at < ending then
        call FF_EV_PlayerEvent(at, FF_ML_LEVELED, slot, FF_EV_heroId[slot], FF_ML_HERO_MARK)
    endif
endfunction

function FF_EV_SampleEvents takes nothing returns nothing
    local integer first = FF_EV_team[0]
    local integer second = FF_EV_team[1]
    local integer third = FF_EV_team[2]
    local integer last = FF_EV_team[3]
    local integer slot = 1
    set FF_EV_events = 0
    loop
        exitwhen slot > 12
        call FF_EV_SampleCareer(slot)
        set slot = slot + 1
    endloop
    call FF_EV_PlayerEvent(161, FF_ML_FIRST, third * 3, 0, 1)
    call FF_EV_AddEvent(690, FF_ML_KOTH, 0, second, 0, 4)
    call FF_EV_PlayerEvent(1025, FF_ML_TRANSMUTE, third * 3 - 1, 0, 10)
    call FF_EV_PlayerEvent(1240, FF_ML_LEFT, last * 3, 0, 0)
    call FF_EV_PlayerEvent(1694, FF_ML_SPREED, first * 3 - 1, 0, 4)
    call FF_EV_PlayerEvent(1815, FF_ML_KEYITEM, first * 3 - 1, 'I01Z', 1)
    call FF_EV_PlayerEvent(1950, FF_ML_KEYITEM, first * 3 - 2, 'I033', 1)
    call FF_EV_PlayerEvent(2065, FF_ML_KEYITEM, first * 3, 'o00B', 1)
    call FF_EV_PlayerEvent(2130, FF_ML_KEYITEM, second * 3, 'I033', 1)
    call FF_EV_PlayerEvent(2210, FF_ML_KEYITEM, first * 3 - 1, 'I002', 1)
    call FF_EV_AddEvent(FF_EV_length, FF_ML_END, first * 3 - 1, first, 0, 0)
endfunction

// Fills the view with a made-up match of 41:18 that `team` won.
function FF_EV_Sample takes integer team returns nothing
    local integer i = 1
    set FF_EV_length = 2478
    set FF_EV_mode = FF_EV_ModeName()
    set FF_EV_winner = "Team " + I2S(team)
    set FF_EV_team[0] = team
    loop
        exitwhen i > 3
        set FF_EV_team[i] = i
        if i >= team then
            set FF_EV_team[i] = i + 1
        endif
        set i = i + 1
    endloop
    call FF_EV_SamplePlayers()
    call FF_EV_CountPlayers()
    call FF_EV_OrderTeams(team)
    call FF_EV_PlacePoints()
    call FF_EV_SampleShares()
    call FF_EV_SampleEvents()
endfunction
