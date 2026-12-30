// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the match log, what the end screen (49b-endview.j) tells about a game.
//
// Every FF_ML_STEP seconds it notes each player's gold value, the number the website draws a match with: gold sent to
// allies less gold taken from them, gold spent on upgrades and bases, and the worth of the kills (a unit kill counts the
// mean bounty of the troops the standing enemies send out, a hero kill FF_ML_HERO_WORTH).
// It also notes the match's moments (the first hero kill, sprees, the hill, transmutes, who left, which team fell) and
// each player's marks (a base tier reached, hero level 16, base destroyed).
// FF_ML_Freeze takes every player's final numbers when the game is won; they stay as they are while the ended game runs
// on behind the end screen.
//
// Everything here is read from synced game state and is the same on every computer.

globals
    constant integer FF_ML_STEP = 30
    // 5 hours of samples, the most moments and marks kept
    constant integer FF_ML_SAMPLES = 600
    constant integer FF_ML_MOMENTS = 80
    constant integer FF_ML_MARKS = 160
    constant real FF_ML_HERO_WORTH = 275.0
    constant real FF_ML_UNIT_WORTH = 40.0
    // hero kills of one player this close together belong to one spree; a spree counts from 3 kills on
    constant integer FF_ML_SPREE_GAP = 12
    constant integer FF_ML_SPREE = 3
    constant integer FF_ML_HILL_HOLD = 180
    constant integer FF_ML_HERO_MARK = 16
    constant integer FF_ML_NAME_ROOM = 14
    // the prices: parent keys of FF_ML_prices
    constant integer FF_ML_UPGRADES = 1
    constant integer FF_ML_STEPS = 2
    constant integer FF_ML_BASES = 3
    constant integer FF_ML_BUYS = 4
    // a player's final numbers, FF_ML_stat[slot * 16 + key]
    constant integer FF_ML_KILLS = 1
    constant integer FF_ML_LOST = 2
    constant integer FF_ML_HKILLS = 3
    constant integer FF_ML_HLOST = 4
    constant integer FF_ML_RAZED = 5
    constant integer FF_ML_NET = 7
    constant integer FF_ML_TECH = 8
    constant integer FF_ML_ITEMS = 9
    constant integer FF_ML_TRANSMUTES = 10
    constant integer FF_ML_HILL = 11
    constant integer FF_ML_DENIED = 12
    constant integer FF_ML_LEVEL = 13
    constant integer FF_ML_SENT = 14
    // what a moment is about
    constant integer FF_ML_FIRST = 1
    constant integer FF_ML_SPREED = 2
    constant integer FF_ML_KOTH = 3
    constant integer FF_ML_TRANSMUTE = 4
    constant integer FF_ML_LEFT = 5
    constant integer FF_ML_OUT = 6
    constant integer FF_ML_END = 7
    hashtable FF_ML_prices = InitHashtable()
    boolean FF_ML_frozen = false
    integer FF_ML_length = 0
    integer array FF_ML_stat
    // the samples: FF_ML_value[sample * 13 + slot], each sample's second
    real array FF_ML_value
    integer array FF_ML_sampleAt
    integer FF_ML_samples = 0
    real array FF_ML_killGold
    integer array FF_ML_baseGold
    integer array FF_ML_seenKills
    integer array FF_ML_seenHeroKills
    // the moments; a slot or team is 0 when the moment has none
    integer FF_ML_moments = 0
    integer array FF_ML_momentAt
    integer array FF_ML_momentKind
    integer array FF_ML_momentSlot
    integer array FF_ML_momentTeam
    integer array FF_ML_momentWeight
    string array FF_ML_momentText
    string array FF_ML_momentMore
    // the marks: a base tier (1-5), hero level 16, or 0 for a destroyed base
    integer FF_ML_marks = 0
    integer array FF_ML_markAt
    integer array FF_ML_markSlot
    integer array FF_ML_markWhat
    // when a slot stopped playing (0 while it plays), whether it left; who destroyed the last base, and when
    integer array FF_ML_outAt
    boolean array FF_ML_left
    integer FF_ML_lastRazer = 0
    integer FF_ML_lastRazeAt = -99
    boolean array FF_ML_teamPlayed
    boolean array FF_ML_teamOut
    boolean array FF_ML_heroMarked
    integer array FF_ML_tierSeen
    // each killer's running spree
    boolean FF_ML_firstBlood = false
    integer array FF_ML_spreeN
    integer array FF_ML_spreeFrom
    integer array FF_ML_spreeLast
    integer array FF_ML_spreeMoment
    // the hill's running hold, and the transmutes that landed
    integer FF_ML_hillTeam = 0
    integer FF_ML_hillFor = 0
    integer FF_ML_hillMoment = -1
    integer FF_ML_hits = 0
    integer array FF_ML_seenHits
    integer FF_ML_ticks = 0
    // the bases by the troop they send out (an index of udg_spawn_unit, 0 = footman)
    string array FF_ML_race
    integer array FF_ML_tier
    string array FF_ML_model
    real array FF_ML_modelScale
endglobals

function FF_ML_Now takes nothing returns integer
    return R2I(TimerGetElapsed(FF_gameTimer))
endfunction

// A player's name without the number of their account, cut to the length every page has room for.
function FF_ML_Name takes integer slot returns string
    local string name = udg_orig_player_name[slot]
    local integer i = 0
    loop
        exitwhen i >= StringLength(name) or SubString(name, i, i + 1) == "#"
        set i = i + 1
    endloop
    if i > FF_ML_NAME_ROOM then
        return SubString(name, 0, FF_ML_NAME_ROOM - 2) + ".."
    endif
    return SubString(name, 0, i)
endfunction

//===========================================================================
// Bases and prices
//===========================================================================
function FF_ML_Look takes integer troop, string race, integer tier, string model, real scale returns nothing
    set FF_ML_race[troop] = race
    set FF_ML_tier[troop] = tier
    set FF_ML_model[troop] = model
    set FF_ML_modelScale[troop] = scale
endfunction

// The race, tier and look of the base that sends out each troop (udg_base_troop).
function FF_ML_Looks takes nothing returns nothing
    call FF_ML_Look(0, "Human", 0, "Buildings\\Human\\HumanBarracks\\HumanBarracks.mdl", 1.1)
    call FF_ML_Look(1, "Human", 4, "buildings\\human\\TownHall\\TownHall.mdl", 1.0)
    call FF_ML_Look(2, "Human", 5, "buildings\\human\\TownHall\\TownHall.mdl", 1.1)
    call FF_ML_Look(3, "Night Elf", 1, "buildings\\nightelf\\TreeofLife\\TreeofLife.mdl", 1.1)
    call FF_ML_Look(4, "Night Elf", 4, "buildings\\nightelf\\TreeofLife\\TreeofLife.mdl", 1.1)
    call FF_ML_Look(5, "Night Elf", 5, "buildings\\nightelf\\TreeofLife\\TreeofLife.mdl", 1.25)
    call FF_ML_Look(6, "Orc", 3, "buildings\\orc\\Beastiary\\Beastiary.mdl", 1.2)
    call FF_ML_Look(7, "Undead", 4, "buildings\\undead\\Necropolis\\Necropolis.mdl", 1.0)
    call FF_ML_Look(8, "Undead", 5, "buildings\\undead\\Necropolis\\Necropolis.mdl", 1.2)
    call FF_ML_Look(9, "Elintian", 1, "Buildings\\Undead\\Slaughterhouse\\Slaughterhouse.mdl", 1.1)
    call FF_ML_Look(10, "Elintian", 3, "Buildings\\NightElf\\ChimaeraRoost\\ChimaeraRoost.mdl", 1.1)
    call FF_ML_Look(11, "Elintian", 4, "Buildings\\Human\\GryphonAviary\\GryphonAviary.mdl", 1.15)
    call FF_ML_Look(12, "Elintian", 5, "Buildings\\Human\\GryphonAviary\\GryphonAviary.mdl", 1.3)
    call FF_ML_Look(13, "Undead", 2, "buildings\\undead\\Crypt\\Crypt.mdl", 1.2)
    call FF_ML_Look(14, "Human", 3, "buildings\\human\\ArcaneSanctum\\ArcaneSanctum.mdl", 1.1)
    call FF_ML_Look(15, "Night Elf", 3, "buildings\\nightelf\\TreeofLife\\TreeofLife.mdl", 1.1)
    call FF_ML_Look(16, "Orc", 2, "buildings\\orc\\GreatHall\\GreatHall.mdl", 1.1)
    call FF_ML_Look(17, "Undead", 1, "buildings\\undead\\Necropolis\\Necropolis.mdl", 1.0)
    call FF_ML_Look(18, "Human", 2, "buildings\\human\\TownHall\\TownHall.mdl", 1.1)
    call FF_ML_Look(19, "Undead", 3, "buildings\\undead\\Graveyard\\Graveyard.mdl", 1.2)
    call FF_ML_Look(20, "Elintian", 2, "Buildings\\Other\\SacrificialAltar\\SacrificialAltar.mdl", 1.1)
    call FF_ML_Look(21, "Human", 1, "buildings\\human\\HumanBarracks\\HumanBarracks.mdl", 1.1)
    call FF_ML_Look(22, "Night Elf", 2, "buildings\\nightelf\\TreeofLife\\TreeofLife.mdl", 1.1)
    call FF_ML_Look(23, "Orc", 1, "buildings\\orc\\OrcBarracks\\OrcBarracks.mdl", 1.2)
    call FF_ML_Look(24, "Orc", 4, "buildings\\orc\\TaurenTotem\\TaurenTotem.mdl", 1.2)
    call FF_ML_Look(25, "Orc", 5, "buildings\\orc\\TaurenTotem\\TaurenTotem.mdl", 1.3)
endfunction

function FF_ML_PriceUpgrade takes integer id, integer first, integer step returns nothing
    call SaveInteger(FF_ML_prices, FF_ML_UPGRADES, id, first)
    call SaveInteger(FF_ML_prices, FF_ML_STEPS, id, step)
endfunction

// What upgrades (first level, more per level) and bases cost.
function FF_ML_PriceTech takes nothing returns nothing
    call FF_ML_PriceUpgrade('R000', 300, 150)
    call FF_ML_PriceUpgrade('R001', 100, 50)
    call FF_ML_PriceUpgrade('R002', 100, 50)
    call FF_ML_PriceUpgrade('R003', 100, 50)
    call FF_ML_PriceUpgrade('R004', 150, 150)
    call FF_ML_PriceUpgrade('R005', 100, 50)
    call FF_ML_PriceUpgrade('R006', 200, 50)
    call FF_ML_PriceUpgrade('R007', 200, 50)
    call FF_ML_PriceUpgrade('R008', 200, 100)
    call FF_ML_PriceUpgrade('R009', 500, 0)
    call FF_ML_PriceUpgrade('R00A', 400, 100)
    call FF_ML_PriceUpgrade('R00C', 600, 0)
    call FF_ML_PriceUpgrade('R00H', 500, 0)
    call FF_ML_PriceUpgrade('R00K', 250, 25)
    call FF_ML_PriceUpgrade('R00L', 200, 0)
    call FF_ML_PriceUpgrade('R00M', 250, 25)
    call FF_ML_PriceUpgrade('R00P', 500, 300)
    call FF_ML_PriceUpgrade('R00Q', 200, 75)
    call FF_ML_PriceUpgrade('R00V', 10000, 50)
    call FF_ML_PriceUpgrade('Rhac', 500, 150)
    call FF_ML_PriceUpgrade('Rhan', 125, 150)
    call FF_ML_PriceUpgrade('Rhar', 125, 50)
    call FF_ML_PriceUpgrade('Rhme', 100, 50)
    call FF_ML_PriceUpgrade('Robs', 150, 150)
    call FF_ML_PriceUpgrade('Rugf', 150, 150)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'e00G', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h002', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h003', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00B', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00C', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00D', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00G', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00H', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00I', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00J', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00L', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00M', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00N', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00O', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00V', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00W', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00X', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h00Z', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h012', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h013', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h016', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h017', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'n01N', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'u00B', 800)
endfunction

// What the shops ask for items, and the team shop for a colossal.
function FF_ML_PriceItems takes nothing returns nothing
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I002', 30000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I003', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I004', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I005', 7500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I006', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I008', 1200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I009', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00B', 1650)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00C', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00D', 600)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00E', 600)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00F', 650)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00G', 900)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00H', 1250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00I', 13000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00K', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00L', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00M', 1350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00N', 600)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00O', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00Q', 950)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00S', 950)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00Z', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I017', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01D', 10000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01I', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01P', 275)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01Q', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01S', 550)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01Y', 150)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01Z', 10000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I020', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I021', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I022', 450)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I024', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02F', 40)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02J', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02L', 1100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02O', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02P', 3000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02T', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02U', 850)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02W', 350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02X', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I033', 5000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I03C', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I03N', 1300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I03Z', 350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I042', 1350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I048', 10000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I04B', 750)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ankh', 700)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'belv', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'bgst', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'brac', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ciri', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ckng', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'clfm', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'clsd', 25)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'cnob', 3250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'crys', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'desc', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'evtl', 350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'frhg', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'gobm', 125)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'hval', 350)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'lgdh', 450)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'lhst', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'mcou', 150)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'modt', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'nspi', 12000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'o00B', 16000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ofro', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'olig', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'oven', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pams', 50)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pmna', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pnvu', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'prvt', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rag1', 2750)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rat9', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ratf', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rde3', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rin1', 1200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rlif', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rst1', 2000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'rwiz', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'sand', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'sbch', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'spre', 900)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'sreg', 50)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'sres', 225)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'sror', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'srrc', 2500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ssil', 75)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'stel', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'stwa', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tcas', 125)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tgrh', 125)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tmmt', 600)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tret', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ward', 500)
endfunction

// The troop a base of this type sends out, as an index of udg_spawn_unit; 0 is the footman.
function FF_ML_TroopOfBase takes integer id returns integer
    local integer i = 0
    loop
        exitwhen i > FF_US_BASE_TYPES
        if udg_base_type[i] == id then
            return udg_base_troop[i]
        endif
        set i = i + 1
    endloop
    return 0
endfunction

//===========================================================================
// Gold
//===========================================================================
// Gold sent to allies less gold taken from them; below 0 for someone who took more.
function FF_ML_Net takes integer slot returns integer
    local player p = Player(slot - 1)
    local integer net = FF_st_poolOut[slot] + GetPlayerScore(p, PLAYER_SCORE_GOLD_GIVEN) - FF_st_poolIn[slot] - GetPlayerScore(p, PLAYER_SCORE_GOLD_RECEIVED)
    set p = null
    return net
endfunction

// The gold a player's counted purchases of a kind (FF_US_ITEM, FF_US_UNIT, FF_US_PAWN) are worth.
function FF_ML_Bought takes integer slot, integer kind returns integer
    local integer key = FF_us_CountKey(slot, kind)
    local integer order = FF_us_OrderKey(slot, kind)
    local integer i = 0
    local integer id
    local integer sum = 0
    loop
        exitwhen i >= FF_us_n[key]
        set id = LoadInteger(FF_us_ht, order, i)
        set sum = sum + LoadInteger(FF_us_ht, key, id) * LoadInteger(FF_ML_prices, FF_ML_BUYS, id)
        set i = i + 1
    endloop
    return sum
endfunction

function FF_ML_ItemGold takes integer slot returns integer
    return IMaxBJ(0, FF_ML_Bought(slot, FF_US_ITEM) + FF_ML_Bought(slot, FF_US_UNIT) - FF_ML_Bought(slot, FF_US_PAWN))
endfunction

// The gold a player spent on upgrades and on their base. An upgrade's level costs `first` + `step` for every level
// before it.
function FF_ML_TechGold takes integer slot returns integer
    local integer key = FF_us_CountKey(slot, FF_US_RSCH)
    local integer levels = FF_us_CountKey(slot, FF_US_RLVL)
    local integer order = FF_us_OrderKey(slot, FF_US_RSCH)
    local integer i = 0
    local integer id
    local integer n
    local integer sum = FF_ML_baseGold[slot]
    loop
        exitwhen i >= FF_us_n[key]
        set id = LoadInteger(FF_us_ht, order, i)
        set n = LoadInteger(FF_us_ht, key, id)
        set sum = sum + LoadInteger(FF_ML_prices, FF_ML_UPGRADES, id) * n + LoadInteger(FF_ML_prices, FF_ML_STEPS, id) * (LoadInteger(FF_us_ht, levels, id) - n)
        set i = i + 1
    endloop
    return sum
endfunction

// What a unit kill is worth to a player now: the mean bounty of the troops the standing enemies send out.
function FF_ML_UnitWorth takes integer slot returns real
    local integer enemy = 1
    local integer troop
    local integer n = 0
    local real sum = 0.0
    loop
        exitwhen enemy > 12
        if FF_SideOf(enemy) != FF_SideOf(slot) and udg_player_active[enemy] then
            set troop = FF_ML_TroopOfBase(GetUnitTypeId(udg_base[enemy]))
            if troop != 0 then
                set sum = sum + udg_unit_bounty_base[troop] + udg_unit_bounty_num_dice[troop] * (udg_unit_bounty_dice_sides[troop] + 1) / 2.0
                set n = n + 1
            endif
        endif
        set enemy = enemy + 1
    endloop
    if n == 0 then
        return FF_ML_UNIT_WORTH
    endif
    return sum / n
endfunction

// Notes every player's gold value; a player who is out has none.
function FF_ML_Sample takes nothing returns nothing
    local integer slot = 1
    local integer row = FF_ML_samples * 13
    if FF_ML_samples >= FF_ML_SAMPLES then
        return
    endif
    loop
        exitwhen slot > 12
        set FF_ML_killGold[slot] = FF_ML_killGold[slot] + (udg_unit_kills[slot] - FF_ML_seenKills[slot]) * FF_ML_UnitWorth(slot) + (udg_hero_kills[slot] - FF_ML_seenHeroKills[slot]) * FF_ML_HERO_WORTH
        set FF_ML_seenKills[slot] = udg_unit_kills[slot]
        set FF_ML_seenHeroKills[slot] = udg_hero_kills[slot]
        if udg_player_active[slot] then
            set FF_ML_value[row + slot] = IMaxBJ(0, FF_ML_Net(slot) - FF_st_inhIn[slot]) + FF_ML_TechGold(slot) + FF_ML_killGold[slot]
        else
            set FF_ML_value[row + slot] = 0.0
        endif
        set slot = slot + 1
    endloop
    set FF_ML_sampleAt[FF_ML_samples] = FF_ML_Now()
    set FF_ML_samples = FF_ML_samples + 1
endfunction

//===========================================================================
// Moments and marks
//===========================================================================
// Notes a moment; `weight` says which one stays when two are too close together on the page. Returns its number.
function FF_ML_Moment takes integer kind, integer slot, integer team, integer weight, string text, string more returns integer
    if FF_ML_moments >= FF_ML_MOMENTS then
        return FF_ML_MOMENTS
    endif
    set FF_ML_momentAt[FF_ML_moments] = FF_ML_Now()
    set FF_ML_momentKind[FF_ML_moments] = kind
    set FF_ML_momentSlot[FF_ML_moments] = slot
    set FF_ML_momentTeam[FF_ML_moments] = team
    set FF_ML_momentWeight[FF_ML_moments] = weight
    set FF_ML_momentText[FF_ML_moments] = text
    set FF_ML_momentMore[FF_ML_moments] = more
    set FF_ML_moments = FF_ML_moments + 1
    return FF_ML_moments - 1
endfunction

function FF_ML_Mark takes integer slot, integer what returns nothing
    if FF_ML_marks < FF_ML_MARKS then
        set FF_ML_markAt[FF_ML_marks] = FF_ML_Now()
        set FF_ML_markSlot[FF_ML_marks] = slot
        set FF_ML_markWhat[FF_ML_marks] = what
        set FF_ML_marks = FF_ML_marks + 1
    endif
endfunction

// A hero kill: the first one of the game is a moment, and so is a spree, which grows with every kill.
function FF_ML_OnHeroKill takes integer killer, integer loser returns nothing
    local integer now = FF_ML_Now()
    local integer n
    if not FF_ML_firstBlood then
        set FF_ML_firstBlood = true
        call FF_ML_Moment(FF_ML_FIRST, killer, 0, 80, "First hero kill: " + FF_ML_Name(killer) + " on " + FF_ML_Name(loser), "The first of the match")
    endif
    if FF_ML_spreeN[killer] > 0 and now - FF_ML_spreeLast[killer] <= FF_ML_SPREE_GAP then
        set FF_ML_spreeN[killer] = FF_ML_spreeN[killer] + 1
    else
        set FF_ML_spreeN[killer] = 1
        set FF_ML_spreeFrom[killer] = now
    endif
    set FF_ML_spreeLast[killer] = now
    set n = FF_ML_spreeN[killer]
    if n == FF_ML_SPREE then
        set FF_ML_spreeMoment[killer] = FF_ML_Moment(FF_ML_SPREED, killer, 0, 0, "", "")
    endif
    if n >= FF_ML_SPREE then
        set FF_ML_momentWeight[FF_ML_spreeMoment[killer]] = 30 + 10 * n
        set FF_ML_momentText[FF_ML_spreeMoment[killer]] = FF_ML_Name(killer) + " kills " + I2S(n) + " heroes in " + I2S(IMaxBJ(1, now - FF_ML_spreeFrom[killer])) + " seconds"
        set FF_ML_momentMore[FF_ML_spreeMoment[killer]] = "A spree for team " + I2S(udg_teamnumber[killer])
    endif
endfunction

// Notes who destroyed a base now; 0 for nobody in a player slot.
function FF_ML_NoteRaze takes integer slot returns nothing
    if slot != 0 then
        set FF_ML_lastRazer = slot
        set FF_ML_lastRazeAt = FF_ML_Now()
    endif
endfunction

function FF_ML_OnDeath takes nothing returns nothing
    local unit dead = GetDyingUnit()
    local integer loser = FF_st_Slot(GetOwningPlayer(dead))
    local integer killer = 0
    if FF_ML_frozen or loser == 0 then
        set dead = null
        return
    endif
    if GetKillingUnit() != null then
        set killer = FF_st_Slot(GetOwningPlayer(GetKillingUnit()))
    endif
    if killer != 0 and FF_SideOf(killer) != FF_SideOf(loser) then
        if dead == udg_base[loser] then
            call FF_ML_NoteRaze(killer)
        elseif IsUnitType(dead, UNIT_TYPE_HERO) and not IsUnitIllusion(dead) then
            call FF_ML_OnHeroKill(killer, loser)
        endif
    endif
    set dead = null
endfunction

// A base upgrade: its price, and a mark when the base has never been that high.
function FF_ML_OnUpgrade takes nothing returns nothing
    local unit u = GetTriggerUnit()
    local integer slot = FF_st_Slot(GetOwningPlayer(u))
    local integer tier
    if slot > 0 and FF_us_IsBase(u) and not FF_ML_frozen then
        set FF_ML_baseGold[slot] = FF_ML_baseGold[slot] + LoadInteger(FF_ML_prices, FF_ML_BASES, GetUnitTypeId(u))
        set tier = FF_ML_tier[FF_ML_TroopOfBase(GetUnitTypeId(u))]
        if tier > FF_ML_tierSeen[slot] then
            set FF_ML_tierSeen[slot] = tier
            call FF_ML_Mark(slot, tier)
        endif
    endif
    set u = null
endfunction

// Notes who stopped playing since the last second, and which teams are out.
function FF_ML_PollPlayers takes nothing returns nothing
    local integer slot = 1
    local integer team
    local string more
    loop
        exitwhen slot > 12
        set team = (slot - 1) / 3 + 1
        if FF_gr_participant[slot] then
            set FF_ML_teamPlayed[team] = true
            if FF_ML_outAt[slot] == 0 and (not udg_player_active[slot] or FF_st_state[slot] == FF_ST_LEFT) then
                set FF_ML_outAt[slot] = IMaxBJ(1, FF_ML_Now())
                call FF_ML_Mark(slot, 0)
                if FF_st_state[slot] == FF_ST_LEFT then
                    set FF_ML_left[slot] = true
                    call FF_ML_Moment(FF_ML_LEFT, slot, team, 70, FF_ML_Name(slot) + " leaves the game", "Team " + I2S(team) + " plays on without them")
                endif
            endif
            if FF_ML_outAt[slot] == 0 and not FF_ML_heroMarked[slot] and GetHeroLevel(udg_herO[slot]) >= FF_ML_HERO_MARK then
                set FF_ML_heroMarked[slot] = true
                call FF_ML_Mark(slot, FF_ML_HERO_MARK)
            endif
        endif
        set slot = slot + 1
    endloop
    set team = 1
    loop
        exitwhen team > 4
        if FF_ML_teamPlayed[team] and not FF_ML_teamOut[team] and END_TeamAllInactive(team) then
            set FF_ML_teamOut[team] = true
            set more = "Nobody of them is left"
            if FF_ML_Now() - FF_ML_lastRazeAt <= 3 then
                set more = FF_ML_Name(FF_ML_lastRazer) + " razes the last base"
            endif
            call FF_ML_Moment(FF_ML_OUT, 0, team, 90, "Team " + I2S(team) + " is out", more)
        endif
        set team = team + 1
    endloop
endfunction

// A team that holds the hill for three minutes without a break makes a moment, which grows by the minute.
function FF_ML_PollHill takes nothing returns nothing
    local integer slot = 0
    local integer team = 0
    if udg_KOTH_Player != null then
        set slot = FF_st_Slot(udg_KOTH_Player)
    endif
    if slot > 0 then
        set team = udg_teamnumber[slot]
    endif
    if team != FF_ML_hillTeam then
        set FF_ML_hillTeam = team
        set FF_ML_hillFor = 0
        set FF_ML_hillMoment = -1
    elseif team > 0 then
        set FF_ML_hillFor = FF_ML_hillFor + 1
        if FF_ML_hillFor == FF_ML_HILL_HOLD then
            set FF_ML_hillMoment = FF_ML_Moment(FF_ML_KOTH, 0, team, 0, "", "Without a break")
        endif
        if FF_ML_hillMoment >= 0 and ModuloInteger(FF_ML_hillFor, 60) == 0 then
            set FF_ML_momentWeight[FF_ML_hillMoment] = 45 + FF_ML_hillFor / 60
            set FF_ML_momentText[FF_ML_hillMoment] = "Team " + I2S(team) + " holds the hill for " + I2S(FF_ML_hillFor / 60) + " minutes"
        endif
    endif
endfunction

// The first and the tenth transmute that lands.
function FF_ML_PollTransmutes takes nothing returns nothing
    local integer slot = 1
    local integer before = FF_ML_hits
    loop
        exitwhen slot > 12
        if FF_st_tmHits[slot] > FF_ML_seenHits[slot] then
            set FF_ML_hits = FF_ML_hits + FF_st_tmHits[slot] - FF_ML_seenHits[slot]
            set FF_ML_seenHits[slot] = FF_st_tmHits[slot]
            if before < 1 then
                call FF_ML_Moment(FF_ML_TRANSMUTE, slot, 0, 48, FF_ML_Name(slot) + " lands the first transmute", "The first of the match")
            elseif before < 10 and FF_ML_hits >= 10 then
                call FF_ML_Moment(FF_ML_TRANSMUTE, slot, 0, 47, FF_ML_Name(slot) + " lands a transmute", "The 10th of the match")
            endif
            set before = FF_ML_hits
        endif
        set slot = slot + 1
    endloop
endfunction

// Once a second while the game runs.
function FF_ML_Tick takes nothing returns nothing
    if FF_ML_frozen then
        call DestroyTimer(GetExpiredTimer())
        return
    endif
    set FF_ML_ticks = FF_ML_ticks + 1
    call FF_ML_PollPlayers()
    call FF_ML_PollHill()
    call FF_ML_PollTransmutes()
    if ModuloInteger(FF_ML_ticks, FF_ML_STEP) == 0 then
        call FF_ML_Sample()
    endif
endfunction

//===========================================================================
// The final numbers
//===========================================================================
// Reads a player's numbers as they are now.
function FF_ML_Count takes integer slot returns nothing
    local player p = Player(slot - 1)
    local integer at = slot * 16
    set FF_ML_stat[at + FF_ML_KILLS] = udg_unit_kills[slot]
    set FF_ML_stat[at + FF_ML_LOST] = udg_unit_deaths[slot]
    set FF_ML_stat[at + FF_ML_HKILLS] = udg_hero_kills[slot]
    set FF_ML_stat[at + FF_ML_HLOST] = udg_hero_deaths[slot]
    set FF_ML_stat[at + FF_ML_RAZED] = GetPlayerScore(p, PLAYER_SCORE_STRUCT_RAZED)
    set FF_ML_stat[at + FF_ML_NET] = FF_ML_Net(slot)
    set FF_ML_stat[at + FF_ML_TECH] = FF_ML_TechGold(slot)
    set FF_ML_stat[at + FF_ML_ITEMS] = FF_ML_ItemGold(slot)
    set FF_ML_stat[at + FF_ML_TRANSMUTES] = FF_st_tmHits[slot]
    set FF_ML_stat[at + FF_ML_HILL] = FF_st_kothGold[slot]
    set FF_ML_stat[at + FF_ML_DENIED] = FF_st_denyOwn[slot]
    set FF_ML_stat[at + FF_ML_LEVEL] = IMaxBJ(FF_st_heroLvl[slot], GetHeroLevel(udg_herO[slot]))
    set FF_ML_stat[at + FF_ML_SENT] = FF_st_poolOut[slot] + GetPlayerScore(p, PLAYER_SCORE_GOLD_GIVEN)
    set p = null
endfunction

// Reads everybody's numbers; the match lasted until now.
function FF_ML_CountAll takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        call FF_ML_Count(slot)
        set slot = slot + 1
    endloop
    set FF_ML_length = IMaxBJ(1, FF_ML_Now())
endfunction

function FF_ML_TeamHeroKills takes integer team returns integer
    return FF_ML_stat[(team * 3 - 2) * 16 + FF_ML_HKILLS] + FF_ML_stat[(team * 3 - 1) * 16 + FF_ML_HKILLS] + FF_ML_stat[team * 3 * 16 + FF_ML_HKILLS]
endfunction

// The game is won by `team`: the last poll, the final numbers and the last moment. The log is closed afterwards.
function FF_ML_Freeze takes integer team, string winner returns nothing
    local integer other = 1
    local integer best = 0
    local integer lead
    local string text = winner + " wins"
    local string more
    if FF_ML_frozen then
        return
    endif
    call FF_ML_PollPlayers()
    call FF_ML_CountAll()
    loop
        exitwhen other > 4
        if other != team and FF_ML_teamPlayed[other] and (best == 0 or FF_ML_TeamHeroKills(other) > FF_ML_TeamHeroKills(best)) then
            set best = other
        endif
        set other = other + 1
    endloop
    if FF_ML_Now() - FF_ML_lastRazeAt <= 3 then
        set text = "Final strike by " + FF_ML_Name(FF_ML_lastRazer) + ". " + text
    endif
    set more = I2S(FF_ML_TeamHeroKills(team)) + " hero kills"
    if best != 0 then
        set lead = FF_ML_TeamHeroKills(team) - FF_ML_TeamHeroKills(best)
        if lead > 0 then
            set more = more + ", " + I2S(lead) + " more than team " + I2S(best)
        elseif lead < 0 then
            set more = more + ", " + I2S(-lead) + " fewer than team " + I2S(best)
        endif
    endif
    // the last team's fall is the end itself
    if FF_ML_moments > 0 and FF_ML_momentKind[FF_ML_moments - 1] == FF_ML_OUT and FF_ML_momentAt[FF_ML_moments - 1] == FF_ML_Now() then
        set FF_ML_moments = FF_ML_moments - 1
    endif
    call FF_ML_Moment(FF_ML_END, 0, team, 100, text, more)
    set FF_ML_frozen = true
endfunction

// Called from FF_MapInit (50-debug.j).
function FF_ML_Init takes nothing returns nothing
    local trigger deaths = CreateTrigger()
    local trigger upgrades = CreateTrigger()
    call FF_ML_Looks()
    call FF_ML_PriceTech()
    call FF_ML_PriceItems()
    call TriggerRegisterAnyUnitEventBJ(deaths, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(deaths, function FF_ML_OnDeath)
    call TriggerRegisterAnyUnitEventBJ(upgrades, EVENT_PLAYER_UNIT_UPGRADE_FINISH)
    call TriggerAddAction(upgrades, function FF_ML_OnUpgrade)
    call TimerStart(CreateTimer(), 1.0, true, function FF_ML_Tick)
    set deaths = null
    set upgrades = null
endfunction
