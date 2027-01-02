// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Teams" of the end screen: the four teams side by side, and
// the player's own numbers beside their rebuilt base; a watcher goes through all players. Also the names of the numbers and the
// medals, which the page "Stats" uses, too.

globals
    // the numbers' names, the columns of the table and the tiles of the Teams page
    string array FF_EP_statName
    integer array FF_EP_tableKey
    real array FF_EP_tableRight
    integer array FF_EP_youKey
    // the name below the hero, the ten tiles, and the arrows with which a watcher goes through the players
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
endglobals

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
    call FF_EP_Text(FF_EP_TEAMS, x, y + 9.0, 130.0, 30.0, "Bold24", color, text)
    call FF_EP_Box(FF_EP_TEAMS, x, y + 43.0, 112.0, 6.0, FF_FR_INK)
    if n > 0 then
        call FF_EP_Box(FF_EP_TEAMS, x, y + 43.0, RMaxBJ(2.0, 112.0 * n / best), 6.0, bar)
    endif
endfunction

function FF_EP_TeamHead takes integer i, integer key returns nothing
    local integer k = 0
    call FF_EP_Text(FF_EP_TEAMS, 1000.0 + 132.0 * i, 124.0, 132.0, 72.0, "Body18", FF_FR_SOFT, FF_EP_statName[key])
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
    call FF_EP_Box(FF_EP_TEAMS, 724.0, 124.0, 956.0, 336.0, FF_FR_PANEL)
    call FF_EP_Text(FF_EP_TEAMS, 744.0, 124.0, 250.0, 72.0, "Head36", FF_FR_WHITE, "Teams")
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
        call FF_EP_Box(FF_EP_TEAMS, 724.0, y, 956.0, 60.0, panel)
        call FF_EP_Text(FF_EP_TEAMS, 744.0, y, 90.0, 60.0, "Head42", FF_FR_WHITE, FF_FR_Nth(FF_EV_place[team]))
        call FF_EP_Text(FF_EP_TEAMS, 836.0, y + 4.0, 160.0, 28.0, "Bold22", FF_FR_WHITE, name)
        call FF_EP_Text(FF_EP_TEAMS, 836.0, y + 31.0, 160.0, 24.0, "Body18", FF_FR_SOFT, FF_EP_TeamNote(team))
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
    call BlzFrameSetVisible(FF_EP_Box(FF_EP_TEAMS, x, 800.0, 48.0, 84.0, FF_FR_BUTTON), FF_EP_watcher)
    call BlzFrameSetVisible(FF_EP_Box(FF_EP_TEAMS, x + 2.0, 820.0, 44.0, 44.0, icon), FF_EP_watcher)
    return FF_EP_Press(FF_EP_BROWSING, x, 800.0, 48.0, 84.0)
endfunction

// The lower half of the Teams page: one player, for a watcher any of them.
function FF_EP_MakeYou takes nothing returns nothing
    local integer i = 0
    local real x
    local real y
    call FF_EP_Box(FF_EP_TEAMS, 292.0, 800.0, 340.0, 84.0, FF_FR_INK)
    set FF_EP_youBar = FF_EP_Box(FF_EP_TEAMS, 292.0, 800.0, 340.0, 6.0, FF_FR_INK)
    set FF_EP_youName = FF_EP_TextTo(FF_EP_TEAMS, 292.0, 810.0, 340.0, 38.0, "Bold30", FF_FR_WHITE, "", TEXT_JUSTIFY_CENTER)
    set FF_EP_youHero = FF_EP_TextTo(FF_EP_TEAMS, 292.0, 848.0, 340.0, 28.0, "Body20", FF_FR_SOFT, "", TEXT_JUSTIFY_CENTER)
    set FF_EP_before = FF_EP_MakeBrowser(240.0, "war3mapImported\\ffleft.blp")
    set FF_EP_after = FF_EP_MakeBrowser(636.0, "war3mapImported\\ffright.blp")
    call FF_EP_Box(FF_EP_TEAMS, 724.0, 472.0, 956.0, 52.0, FF_FR_MINE)
    set FF_EP_youWho = FF_EP_Text(FF_EP_TEAMS, 744.0, 472.0, 340.0, 52.0, "Head30", FF_FR_WHITE, "")
    call FF_EP_TextTo(FF_EP_TEAMS, 1080.0, 472.0, 580.0, 52.0, "Body20", FF_FR_WHITE, "Place among all " + I2S(FF_EV_players) + " players, and share of the team", TEXT_JUSTIFY_RIGHT)
    loop
        exitwhen i > 9
        set x = 724.0 + 192.8 * ModuloInteger(i, 5)
        set y = 532.0 + 180.0 * (i / 5)
        call FF_EP_Box(FF_EP_TEAMS, x, y, 184.8, 172.0, FF_FR_PANEL)
        set FF_EP_youMedal[i] = FF_EP_Box(FF_EP_TEAMS, x + 126.0, y + 86.0, 50.0, 50.0, FF_FR_PANEL)
        set FF_EP_youTop[i] = FF_EP_Text(FF_EP_TEAMS, x + 16.0, y + 10.0, 166.0, 28.0, "Body20", FF_FR_WHITE, "")
        set FF_EP_youBig[i] = FF_EP_Text(FF_EP_TEAMS, x + 16.0, y + 40.0, 166.0, 56.0, "Head46", FF_FR_WHITE, "")
        set FF_EP_youPlace[i] = FF_EP_Text(FF_EP_TEAMS, x + 16.0, y + 106.0, 166.0, 28.0, "Bold20", FF_FR_WHITE, "")
        set FF_EP_youPart[i] = FF_EP_Text(FF_EP_TEAMS, x + 16.0, y + 134.0, 166.0, 26.0, "Body18", FF_FR_SOFT, "")
        set i = i + 1
    endloop
    call FF_EP_ShowYou()
endfunction
