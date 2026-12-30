// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the match as the end screen shows it.
//
// The pages (49d-endpages.j) read only what is here: who played, the order of the teams, every player's numbers, each
// player's share of the gold value over the match, and the moments. FF_EV_FromLog fills it from the match log
// (46-matchlog.j) of a won game. In debug mode "-endscreen" fills it with a made-up match instead (FF_EV_Sample), in
// which the players of the running game keep their names, heroes and troops.

globals
    // how many steps the match is drawn in, and the gold value everybody starts with, so that the picture begins even
    constant integer FF_EV_COLUMNS = 30
    constant real FF_EV_START = 500.0
    constant integer FF_EV_MOMENTS = 12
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
    // FF_EV_share[step * 13 + slot]: the player's part of the gold value of everybody who still played, 0 to 1
    real array FF_EV_share
    // the moments, in the order of the match, at most one for every place on the time line
    integer FF_EV_moments = 0
    integer array FF_EV_momentAt
    integer array FF_EV_momentKind
    integer array FF_EV_momentSlot
    string array FF_EV_momentText
    string array FF_EV_momentMore
    integer FF_EV_marks = 0
    integer array FF_EV_markAt
    integer array FF_EV_markSlot
    integer array FF_EV_markWhat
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

// Turns the gold values of one step into shares.
function FF_EV_Share takes integer step returns nothing
    local integer slot = 1
    local real sum = 0.0
    loop
        exitwhen slot > 12
        set sum = sum + FF_EV_share[step * 13 + slot]
        set slot = slot + 1
    endloop
    set slot = 1
    loop
        exitwhen slot > 12 or sum <= 0.0
        set FF_EV_share[step * 13 + slot] = FF_EV_share[step * 13 + slot] / sum
        set slot = slot + 1
    endloop
endfunction

// Whether a player still played in this second.
function FF_EV_PlayedAt takes integer slot, real second returns boolean
    return FF_EV_here[slot] and (FF_EV_outAt[slot] == 0 or FF_EV_outAt[slot] > second)
endfunction

// Whether another moment sits too close on the time line and matters more.
function FF_EV_Crowded takes integer i, integer count, integer gap returns boolean
    local integer other = 0
    loop
        exitwhen other >= count
        if other != i and IAbsBJ(FF_ML_momentAt[other] - FF_ML_momentAt[i]) < gap then
            if FF_ML_momentWeight[other] > FF_ML_momentWeight[i] or (FF_ML_momentWeight[other] == FF_ML_momentWeight[i] and other > i) then
                return true
            endif
        endif
        set other = other + 1
    endloop
    return false
endfunction

function FF_EV_AddMoment takes integer at, integer kind, integer slot, string text, string more returns nothing
    set FF_EV_momentAt[FF_EV_moments] = at
    set FF_EV_momentKind[FF_EV_moments] = kind
    set FF_EV_momentSlot[FF_EV_moments] = slot
    set FF_EV_momentText[FF_EV_moments] = text
    set FF_EV_momentMore[FF_EV_moments] = more
    set FF_EV_moments = FF_EV_moments + 1
endfunction

function FF_EV_AddMark takes integer at, integer slot, integer what returns nothing
    set FF_EV_markAt[FF_EV_marks] = at
    set FF_EV_markSlot[FF_EV_marks] = slot
    set FF_EV_markWhat[FF_EV_marks] = what
    set FF_EV_marks = FF_EV_marks + 1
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
        set slot = slot + 1
    endloop
endfunction

// Every player's share in every step, from the log's last sample before the middle of the step.
function FF_EV_ReadShares takes nothing returns nothing
    local integer step = 0
    local integer sample = 0
    local integer slot
    local real second
    loop
        exitwhen step >= FF_EV_COLUMNS
        set second = (step + 0.5) * FF_EV_length / FF_EV_COLUMNS
        loop
            exitwhen sample + 1 >= FF_ML_samples or FF_ML_sampleAt[sample + 1] > second
            set sample = sample + 1
        endloop
        set slot = 1
        loop
            exitwhen slot > 12
            set FF_EV_share[step * 13 + slot] = 0.0
            if FF_EV_PlayedAt(slot, second) then
                set FF_EV_share[step * 13 + slot] = FF_EV_START
                if sample < FF_ML_samples and FF_ML_sampleAt[sample] <= second then
                    set FF_EV_share[step * 13 + slot] = FF_EV_START + FF_ML_value[sample * 13 + slot]
                endif
            endif
            set slot = slot + 1
        endloop
        call FF_EV_Share(step)
        set step = step + 1
    endloop
endfunction

// The moments that fit on the time line, and all marks.
function FF_EV_ReadMoments takes nothing returns nothing
    local integer i = 0
    local integer gap = FF_EV_length * 52 / 1080 + 1
    local integer slot
    set FF_EV_moments = 0
    set FF_EV_marks = 0
    loop
        exitwhen i >= FF_ML_moments
        if FF_EV_moments < FF_EV_MOMENTS and not FF_EV_Crowded(i, FF_ML_moments, gap) then
            set slot = FF_ML_momentSlot[i]
            if slot == 0 and FF_ML_momentTeam[i] > 0 then
                set slot = -FF_ML_momentTeam[i]
            endif
            call FF_EV_AddMoment(FF_ML_momentAt[i], FF_ML_momentKind[i], slot, FF_ML_momentText[i], FF_ML_momentMore[i])
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_ML_marks
        call FF_EV_AddMark(FF_ML_markAt[i], FF_ML_markSlot[i], FF_ML_markWhat[i])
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
    call FF_EV_ReadShares()
    call FF_EV_ReadMoments()
endfunction

//===========================================================================
// A made-up match for debug mode
//===========================================================================
// The slot of player `i` of the made-up match (0 to 11, the winners first) when `team` wins.
function FF_EV_SampleSlot takes integer i returns integer
    return FF_EV_team[i / 3] * 3 - 2 + ModuloInteger(i, 3)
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

// The gold values grow with the match, each player's in an own way.
function FF_EV_SampleShares takes nothing returns nothing
    local integer step = 0
    local integer slot
    local real part
    loop
        exitwhen step >= FF_EV_COLUMNS
        set part = (step + 0.5) / FF_EV_COLUMNS
        set slot = 1
        loop
            exitwhen slot > 12
            set FF_EV_share[step * 13 + slot] = 0.0
            if FF_EV_PlayedAt(slot, part * FF_EV_length) then
                set FF_EV_share[step * 13 + slot] = 2.0 * FF_EV_START + Pow(part, 1.0 + 0.12 * ModuloInteger(slot * 5, 7)) * (IMaxBJ(0, FF_EV_Stat(slot, FF_ML_NET)) + FF_EV_Stat(slot, FF_ML_TECH) + 55.0 * FF_EV_Stat(slot, FF_ML_KILLS) + FF_ML_HERO_WORTH * FF_EV_Stat(slot, FF_ML_HKILLS))
            endif
            set slot = slot + 1
        endloop
        call FF_EV_Share(step)
        set step = step + 1
    endloop
endfunction

function FF_EV_SampleMoments takes nothing returns nothing
    local integer first = FF_EV_team[0]
    local integer second = FF_EV_team[1]
    local integer third = FF_EV_team[2]
    local integer last = FF_EV_team[3]
    local string star = FF_EV_name[first * 3 - 1]
    set FF_EV_moments = 0
    set FF_EV_marks = 0
    call FF_EV_AddMoment(161, FF_ML_FIRST, third * 3, "First hero kill: " + FF_EV_name[third * 3] + " on " + FF_EV_name[last * 3 - 2], "The first of the match")
    call FF_EV_AddMoment(690, FF_ML_KOTH, -second, "Team " + I2S(second) + " holds the hill for 3 minutes", "Without a break")
    call FF_EV_AddMoment(1025, FF_ML_TRANSMUTE, third * 3 - 1, FF_EV_name[third * 3 - 1] + " lands a transmute", "The 10th of the match")
    call FF_EV_AddMoment(1312, FF_ML_LEFT, last * 3, FF_EV_name[last * 3] + " leaves the game", "Team " + I2S(last) + " plays on without them")
    call FF_EV_AddMoment(1480, FF_ML_OUT, -last, "Team " + I2S(last) + " is out", star + " razes the last base")
    call FF_EV_AddMoment(1694, FF_ML_SPREED, first * 3 - 1, star + " kills 4 heroes in 20 seconds", "A spree for team " + I2S(first))
    call FF_EV_AddMoment(1985, FF_ML_OUT, -third, "Team " + I2S(third) + " is out", FF_EV_name[second * 3 - 1] + " razes the last base")
    call FF_EV_AddMoment(2240, FF_ML_SPREED, second * 3 - 1, FF_EV_name[second * 3 - 1] + " kills 3 heroes in 14 seconds", "A spree for team " + I2S(second))
    call FF_EV_AddMoment(FF_EV_length, FF_ML_END, -first, "Final strike by " + star + ". Team " + I2S(first) + " wins", "46 hero kills, 12 more than team " + I2S(second))
    call FF_EV_AddMark(840, first * 3 - 1, 2)
    call FF_EV_AddMark(1320, first * 3 - 1, 3)
    call FF_EV_AddMark(1530, first * 3 - 1, 16)
    call FF_EV_AddMark(1800, first * 3 - 1, 4)
    call FF_EV_AddMark(1860, first * 3 - 2, 16)
    call FF_EV_AddMark(960, second * 3 - 1, 2)
    call FF_EV_AddMark(1440, second * 3 - 1, 3)
    call FF_EV_AddMark(1620, second * 3 - 1, 16)
    call FF_EV_AddMark(2040, second * 3 - 1, 4)
    call FF_EV_AddMark(1920, second * 3, 16)
    call FF_EV_AddMark(720, third * 3, 2)
    call FF_EV_AddMark(1140, third * 3, 3)
    call FF_EV_AddMark(1312, last * 3, 0)
    call FF_EV_AddMark(1390, last * 3 - 1, 0)
    call FF_EV_AddMark(1480, last * 3 - 2, 0)
    call FF_EV_AddMark(1760, third * 3 - 1, 0)
    call FF_EV_AddMark(1902, third * 3, 0)
    call FF_EV_AddMark(1985, third * 3 - 2, 0)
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
    call FF_EV_SampleShares()
    call FF_EV_SampleMoments()
endfunction
