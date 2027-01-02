// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the match log, what the end screen (49b-endview.j) tells about a game.
//
// Every FF_ML_STEP seconds it notes each player's gold value, the number the website draws a match with: gold sent to
// allies less gold taken from them, gold spent on upgrades and bases, and the worth of the kills (a unit kill counts the
// mean bounty of the troops the standing enemies send out, a hero kill FF_ML_HERO_WORTH).
// It also remembers the last items of every hero, and notes the match's events: base tiers, hero level 16, bases that fell, who left, key items, the first hero kill,
// sprees, the hill, transmutes and the end.
// FF_ML_Freeze takes every player's final numbers when the game is won; they stay as they are while the ended game runs
// on behind the end screen.
//
// Everything here is read from synced game state and is the same on every computer.

globals
    constant integer FF_ML_STEP = 30
    // 5 hours of samples, the most events kept
    constant integer FF_ML_SAMPLES = 600
    constant integer FF_ML_EVENTS = 240
    constant real FF_ML_HERO_WORTH = 275.0
    constant real FF_ML_UNIT_WORTH = 40.0
    // hero kills of one player this close together belong to one spree; a spree counts from 3 kills on
    constant integer FF_ML_SPREE_GAP = 12
    constant integer FF_ML_SPREE = 3
    constant integer FF_ML_HILL_HOLD = 180
    constant integer FF_ML_HERO_MARK = 16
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
    // what an event is about, with its id and number: a base tier reached (base, tier), a hero level (hero, level), a base
    // that fell (base), a player who left, a key item bought or used first (item), the first hero kill, a spree (kills),
    // a hold of the hill (minutes), a transmute (the how manyeth of the match), the end
    constant integer FF_ML_TIERED = 1
    constant integer FF_ML_LEVELED = 2
    constant integer FF_ML_FELL = 3
    constant integer FF_ML_LEFT = 4
    constant integer FF_ML_KEYITEM = 5
    constant integer FF_ML_FIRST = 6
    constant integer FF_ML_SPREED = 7
    constant integer FF_ML_KOTH = 8
    constant integer FF_ML_TRANSMUTE = 9
    constant integer FF_ML_END = 10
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
    // the events in the order they happened; the slot is 0 when a whole team did it
    integer FF_ML_events = 0
    integer array FF_ML_eventAt
    integer array FF_ML_eventKind
    integer array FF_ML_eventSlot
    integer array FF_ML_eventTeam
    integer array FF_ML_eventId
    integer array FF_ML_eventN
    // when a slot stopped playing (0 while it plays), whether it left; who destroyed the last base, and when
    integer array FF_ML_outAt
    boolean array FF_ML_left
    integer FF_ML_lastRazer = 0
    integer FF_ML_lastRazeAt = -99
    boolean array FF_ML_heroMarked
    integer array FF_ML_tierSeen
    // each player's base as it stands or stood last, and the key items seen (4 per slot)
    integer array FF_ML_baseId
    boolean array FF_ML_fallen
    integer array FF_ML_seenItems
    // the items every hero carried last, FF_ML_items[slot * 6 + place]
    integer array FF_ML_items
    hashtable FF_ML_used = InitHashtable()
    // each killer's running spree
    boolean FF_ML_firstBlood = false
    integer array FF_ML_spreeN
    integer array FF_ML_spreeLast
    integer array FF_ML_spreeEvent
    // the hill's running hold, and the transmutes that landed
    integer FF_ML_hillTeam = 0
    integer FF_ML_hillFor = 0
    integer FF_ML_hillEvent = -1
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

// A player's name without the number of their account; Battle.net names have at most 12 letters.
function FF_ML_Name takes integer slot returns string
    return SubString(udg_orig_player_name[slot], 0, FF_Text_End(udg_orig_player_name[slot], "#", 0))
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
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'e013', 400)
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
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h011', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h012', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h013', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h016', 4000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h017', 13500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h022', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h023', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h024', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h025', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h026', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h027', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h028', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h02K', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h02L', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h02M', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h02N', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h02O', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h03J', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h03K', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h03L', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h03W', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h03X', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h040', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h041', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h042', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h04C', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'h04G', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'n01M', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'n01N', 1500)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'u00B', 800)
    call SaveInteger(FF_ML_prices, FF_ML_BASES, 'u011', 250)
endfunction

// What the shops ask for items, and the team shop for a colossal.
function FF_ML_PriceItems takes nothing returns nothing
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I000', 150)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I00K', 950)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I01O', 15)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'I02U', 950)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'hval', 425)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'lgdh', 450)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'lhst', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'mcou', 150)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'modt', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'nams', 50)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'nspi', 12000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'o00B', 16000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ofro', 200)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'olig', 400)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'oven', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pams', 50)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pghe', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pgma', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pmna', 300)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pnvl', 150)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pnvu', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'pres', 200)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'shas', 70)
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
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tgxp', 1000)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tkno', 1250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tmmt', 600)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'tret', 100)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'ward', 500)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'whwd', 250)
    call SaveInteger(FF_ML_prices, FF_ML_BUYS, 'wneg', 450)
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

// A base that sends out this troop (0 when the map has none).
function FF_ML_BaseOf takes integer troop returns integer
    local integer i = 0
    loop
        exitwhen i > FF_US_BASE_TYPES
        if udg_base_type[i] != 0 and udg_base_troop[i] == troop then
            return udg_base_type[i]
        endif
        set i = i + 1
    endloop
    return 0
endfunction

// The troop of a race at a base tier.
function FF_ML_TroopAt takes string race, integer tier returns integer
    local integer troop = 1
    loop
        exitwhen troop >= 25 or (FF_ML_race[troop] == race and FF_ML_tier[troop] == tier)
        set troop = troop + 1
    endloop
    return troop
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
// Events
//===========================================================================
// Notes an event of a player, or of a whole team (`slot` 0). Returns its number. A full log still takes the end.
function FF_ML_Event takes integer kind, integer slot, integer team, integer id, integer n returns integer
    if FF_ML_events >= FF_ML_EVENTS and kind != FF_ML_END then
        return FF_ML_EVENTS
    endif
    set FF_ML_eventAt[FF_ML_events] = FF_ML_Now()
    set FF_ML_eventKind[FF_ML_events] = kind
    set FF_ML_eventSlot[FF_ML_events] = slot
    set FF_ML_eventTeam[FF_ML_events] = team
    set FF_ML_eventId[FF_ML_events] = id
    set FF_ML_eventN[FF_ML_events] = n
    set FF_ML_events = FF_ML_events + 1
    return FF_ML_events - 1
endfunction

function FF_ML_PlayerEvent takes integer kind, integer slot, integer id, integer n returns integer
    return FF_ML_Event(kind, slot, (slot - 1) / 3 + 1, id, n)
endfunction

// A hero kill: the first one of the game is an event, and so is a spree, which grows with every kill.
function FF_ML_OnHeroKill takes integer killer returns nothing
    local integer now = FF_ML_Now()
    if not FF_ML_firstBlood then
        set FF_ML_firstBlood = true
        call FF_ML_PlayerEvent(FF_ML_FIRST, killer, 0, 1)
    endif
    if FF_ML_spreeN[killer] == 0 or now - FF_ML_spreeLast[killer] > FF_ML_SPREE_GAP then
        set FF_ML_spreeN[killer] = 0
    endif
    set FF_ML_spreeN[killer] = FF_ML_spreeN[killer] + 1
    set FF_ML_spreeLast[killer] = now
    if FF_ML_spreeN[killer] == FF_ML_SPREE then
        set FF_ML_spreeEvent[killer] = FF_ML_PlayerEvent(FF_ML_SPREED, killer, 0, FF_ML_SPREE)
    elseif FF_ML_spreeN[killer] > FF_ML_SPREE then
        set FF_ML_eventN[FF_ML_spreeEvent[killer]] = FF_ML_spreeN[killer]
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
            call FF_ML_OnHeroKill(killer)
        endif
    endif
    set dead = null
endfunction

// A base upgrade: its price, and an event when the base has never been that high.
function FF_ML_OnUpgrade takes nothing returns nothing
    local unit u = GetTriggerUnit()
    local integer slot = FF_st_Slot(GetOwningPlayer(u))
    local integer tier
    if slot > 0 and FF_us_IsBase(u) and not FF_ML_frozen then
        set FF_ML_baseGold[slot] = FF_ML_baseGold[slot] + LoadInteger(FF_ML_prices, FF_ML_BASES, GetUnitTypeId(u))
        set tier = FF_ML_tier[FF_ML_TroopOfBase(GetUnitTypeId(u))]
        if tier > FF_ML_tierSeen[slot] then
            set FF_ML_tierSeen[slot] = tier
            call FF_ML_PlayerEvent(FF_ML_TIERED, slot, GetUnitTypeId(u), tier)
        endif
    endif
    set u = null
endfunction

// Notes what a player's hero carries now, in life or death.
function FF_ML_NoteItems takes integer slot returns nothing
    local integer i = 0
    if GetUnitTypeId(udg_herO[slot]) == 0 then
        return
    endif
    loop
        exitwhen i > 5
        set FF_ML_items[slot * 6 + i] = GetItemTypeId(UnitItemInSlot(udg_herO[slot], i))
        set i = i + 1
    endloop
endfunction

// Notes whose base fell and who stopped playing since the last second, and whose hero reached the level that counts.
function FF_ML_PollPlayers takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        if FF_gr_participant[slot] then
            if FF_UnitAlive(udg_base[slot]) then
                set FF_ML_baseId[slot] = GetUnitTypeId(udg_base[slot])
            elseif FF_ML_baseId[slot] != 0 and not FF_ML_fallen[slot] and (not udg_player_active[slot] or FF_ML_left[slot]) then
                set FF_ML_fallen[slot] = true
                call FF_ML_PlayerEvent(FF_ML_FELL, slot, FF_ML_baseId[slot], 0)
            endif
        endif
        if FF_gr_participant[slot] and FF_ML_outAt[slot] == 0 then
            if udg_player_active[slot] then
                call FF_ML_NoteItems(slot)
            endif
            if not udg_player_active[slot] or FF_st_state[slot] == FF_ST_LEFT then
                set FF_ML_outAt[slot] = IMaxBJ(1, FF_ML_Now())
                set FF_ML_left[slot] = FF_st_state[slot] == FF_ST_LEFT
                if FF_ML_left[slot] then
                    call FF_ML_PlayerEvent(FF_ML_LEFT, slot, 0, 0)
                endif
            elseif not FF_ML_heroMarked[slot] and GetHeroLevel(udg_herO[slot]) >= FF_ML_HERO_MARK then
                set FF_ML_heroMarked[slot] = true
                call FF_ML_PlayerEvent(FF_ML_LEVELED, slot, GetUnitTypeId(udg_herO[slot]), FF_ML_HERO_MARK)
            endif
        endif
        set slot = slot + 1
    endloop
endfunction

// The key items a player buys, as the result file has them (FF_us_IsTimedBuy): the ring, both swords and the altar.
function FF_ML_PollItem takes integer slot, integer which, integer kind, integer id returns nothing
    local integer n = LoadInteger(FF_us_ht, FF_us_CountKey(slot, kind), id)
    if n > FF_ML_seenItems[slot * 4 + which] then
        set FF_ML_seenItems[slot * 4 + which] = n
        call FF_ML_PlayerEvent(FF_ML_KEYITEM, slot, id, n)
    endif
endfunction

function FF_ML_PollItems takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        call FF_ML_PollItem(slot, 0, FF_US_ITEM, 'I002')
        call FF_ML_PollItem(slot, 1, FF_US_ITEM, 'I01Z')
        call FF_ML_PollItem(slot, 2, FF_US_ITEM, 'I048')
        call FF_ML_PollItem(slot, 3, FF_US_UNIT, 'o00B')
        set slot = slot + 1
    endloop
endfunction

// The key items that count when they are used, each player's first use of each.
function FF_ML_OnUse takes nothing returns nothing
    local integer slot = FF_st_Slot(GetOwningPlayer(GetTriggerUnit()))
    local integer id = GetItemTypeId(GetManipulatedItem())
    if slot > 0 and (FF_us_IsTimedUse(id) or id == 'I00I') and not FF_ML_frozen and not LoadBoolean(FF_ML_used, slot, id) then
        call SaveBoolean(FF_ML_used, slot, id, true)
        call FF_ML_PlayerEvent(FF_ML_KEYITEM, slot, id, 1)
    endif
endfunction

// A team that holds the hill for three minutes makes an event, which grows by the minute until another team takes it.
// The hill goes back to nobody after every 300 gold, long before that: this pauses the count.
function FF_ML_PollHill takes nothing returns nothing
    local integer slot = 0
    if udg_KOTH_Player != null then
        set slot = FF_st_Slot(udg_KOTH_Player)
    endif
    if slot == 0 then
        return
    endif
    if udg_teamnumber[slot] != FF_ML_hillTeam then
        set FF_ML_hillTeam = udg_teamnumber[slot]
        set FF_ML_hillFor = 0
        set FF_ML_hillEvent = -1
    endif
    set FF_ML_hillFor = FF_ML_hillFor + 1
    if FF_ML_hillFor == FF_ML_HILL_HOLD then
        set FF_ML_hillEvent = FF_ML_Event(FF_ML_KOTH, 0, FF_ML_hillTeam, 0, 0)
    endif
    if FF_ML_hillEvent >= 0 then
        set FF_ML_eventN[FF_ML_hillEvent] = FF_ML_hillFor / 60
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
                call FF_ML_PlayerEvent(FF_ML_TRANSMUTE, slot, 0, 1)
            elseif before < 10 and FF_ML_hits >= 10 then
                call FF_ML_PlayerEvent(FF_ML_TRANSMUTE, slot, 0, 10)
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
    call FF_ML_PollItems()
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

// The game is won by `team`: the last poll and sample, the final numbers and the last event. The log is closed afterwards.
function FF_ML_Freeze takes integer team returns nothing
    local integer striker = 0
    if FF_ML_frozen then
        return
    endif
    call FF_ML_PollPlayers()
    call FF_ML_Sample()
    call FF_ML_CountAll()
    if FF_ML_Now() - FF_ML_lastRazeAt <= 3 then
        set striker = FF_ML_lastRazer
    endif
    call FF_ML_Event(FF_ML_END, striker, team, 0, 0)
    set FF_ML_frozen = true
endfunction

// Called from FF_ES_Init (49e-endshow.j).
function FF_ML_Init takes nothing returns nothing
    local trigger deaths = CreateTrigger()
    local trigger upgrades = CreateTrigger()
    local trigger uses = CreateTrigger()
    call FF_ML_Looks()
    call FF_ML_PriceTech()
    call FF_ML_PriceItems()
    call TriggerRegisterAnyUnitEventBJ(deaths, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(deaths, function FF_ML_OnDeath)
    call TriggerRegisterAnyUnitEventBJ(upgrades, EVENT_PLAYER_UNIT_UPGRADE_FINISH)
    call TriggerAddAction(upgrades, function FF_ML_OnUpgrade)
    call TriggerRegisterAnyUnitEventBJ(uses, EVENT_PLAYER_UNIT_USE_ITEM)
    call TriggerAddAction(uses, function FF_ML_OnUse)
    call TimerStart(CreateTimer(), 1.0, true, function FF_ML_Tick)
    set deaths = null
    set upgrades = null
    set uses = null
endfunction
