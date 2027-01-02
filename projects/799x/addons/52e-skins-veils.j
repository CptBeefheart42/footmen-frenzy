// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): veils, a kind of skin every hero can wear over its head. Only for
// show.
//
// Every hero of a player wears the veil they chose for it (52c-skins-choice.j), whenever they get it, and so do its
// illusions: an illusion without the veil would give away which one is real. This file only draws: who wears what is not
// decided here. Style 0 is nothing; the others are listed in FF_VL_Styles.
//
// Where a hero wears it (FF_VL_Places): a model's "overhead" point floats over the middle of its body, which is not where
// a wolf or a hunched hero has its head; its "head" point moves with the head, but on most riders it is the mount's. So
// each hero has its own point, height and size. A model with a second shape (demon, Robo-Goblin) has a second head point,
// "head alternate"; the first is off in that shape. The game can size an effect on a unit but not move it, so every style
// has one model file per height (tools/veil/make_veil.py), numbered from the lowest.

globals
    constant real FF_VL_TICK = 0.25
    // The ring's height in file number 0, and from one file to the next (LOW and STEP in make_veil.py); the files
    // numbered from FF_VL_FRONT on have it in front of the point (FRONT_FROM).
    constant real FF_VL_LOW = -30.0
    constant real FF_VL_STEP = 10.0
    constant integer FF_VL_FRONT = 100
    hashtable FF_VL_places = null
    // the styles, from 1 on: the first part of their files' names
    string array FF_VL_file
    integer FF_VL_styles = 0
    // who wears a veil: the unit, its type and look (FF_SK_LookOf) when it was dressed, and the veil
    unit array FF_VL_unit
    integer array FF_VL_type
    integer array FF_VL_worn
    effect array FF_VL_veil
    integer FF_VL_count = 0
    group FF_VL_found = null
endglobals

function FF_VL_AddStyle takes string file returns nothing
    set FF_VL_styles = FF_VL_styles + 1
    set FF_VL_file[FF_VL_styles] = file
endfunction

// The styles in the order of their numbers. A new one goes to the end: players' choices are kept by number.
function FF_VL_Styles takes nothing returns nothing
    call FF_VL_AddStyle("ffhaloring")
    call FF_VL_AddStyle("ffholyveil")
    call FF_VL_AddStyle("fflaurel")
endfunction

// The file to draw on a hero on this computer. With an empty name the veil still exists on every computer, which keeps the
// game in step, but this one draws nothing.
function FF_VL_Model takes unit u returns string
    local integer style = FF_SK_Seen(u, FF_SK_VEILS)
    if style == 0 or style > FF_VL_styles then
        return ""
    endif
    return "war3mapImported\\" + FF_VL_file[style] + I2S(LoadInteger(FF_VL_places, GetUnitTypeId(u), 1)) + ".mdx"
endfunction

// A hero's place: the point, how high the ring floats over it, and the size (1: a ring of 34 across). Lengths are the
// hero model's own; the game scales them with the hero.
function FF_VL_Place takes integer id, string point, real high, real size returns nothing
    call SaveStr(FF_VL_places, id, 0, point)
    call SaveInteger(FF_VL_places, id, 1, R2I((high / size - FF_VL_LOW) / FF_VL_STEP + 0.5))
    call SaveReal(FF_VL_places, id, 2, size)
endfunction

// The same for a hero whose head is in front of the point.
function FF_VL_PlaceFront takes integer id, string point, real high, real size returns nothing
    call FF_VL_Place(id, point, high, size)
    call SaveInteger(FF_VL_places, id, 1, LoadInteger(FF_VL_places, id, 1) + FF_VL_FRONT)
endfunction

// The heroes in the order of the roster (shared/hero-numbers), then the shapes their skills turn them into.
function FF_VL_Places takes nothing returns nothing
    call FF_VL_Place('H005', "head", 16.0, 0.82) // Paladin
    call FF_VL_Place('H008', "overhead", -9.0, 1.18) // Archmage
    call FF_VL_Place('H00A', "head", 30.0, 0.88) // Mountain King
    call FF_VL_Place('H009', "head", 20.0, 0.88) // Blood Mage
    call FF_VL_Place('O003', "head", 27.0, 0.94) // Blademaster
    call FF_VL_Place('O004', "head", 15.0, 1.18) // Far Seer
    call FF_VL_Place('O005', "head", 40.0, 1.18) // Tauren Chieftain
    call FF_VL_Place('O006', "head", 50.0, 0.94) // Shadow Hunter
    call FF_VL_Place('U002', "overhead", -1.0, 1.06) // Death Knight
    call FF_VL_Place('U003', "head", 30.0, 1.18) // Lich
    call FF_VL_Place('U004', "head", 35.0, 1.00) // Dread Lord
    call FF_VL_Place('U005', "head", 46.0, 1.18) // Crypt Lord
    call FF_VL_Place('E002', "head", 46.0, 0.88) // Keeper Of The Grove
    call FF_VL_Place('E003', "overhead", -24.0, 1.06) // Priestess Of The Moon
    call FF_VL_Place('E00F', "head", 26.0, 1.12) // Demon Hunter
    call FF_VL_Place('E005', "head", 38.0, 0.94) // Warden
    call FF_VL_Place('N00I', "head", 31.0, 1.12) // Brewmaster
    call FF_VL_Place('E00E', "head", 24.0, 1.00) // Falcon
    call FF_VL_Place('O00D', "overhead", -29.0, 1.12) // Dino Din
    call FF_VL_Place('E00T', "head", 10.0, 0.76) // Heavenly Death Healer
    call FF_VL_Place('N01C', "head", 24.0, 1.18) // Alchemist
    call FF_VL_Place('N00P', "head", 28.0, 1.18) // Pit Lord
    call FF_VL_Place('E00U', "overhead", 1.0, 1.18) // The Craziest Cat Ever
    call FF_VL_Place('E007', "head", 46.0, 0.88) // Edge
    call FF_VL_Place('O01B', "head", 18.0, 0.82) // Monkey King
    call FF_VL_Place('N00O', "head", 40.0, 1.41) // Avalanche
    call FF_VL_Place('E00A', "head", 22.0, 0.76) // Jaood
    call FF_VL_Place('O008', "head", 50.0, 1.18) // Fox
    call FF_VL_Place('N015', "head", 12.0, 0.76) // Hatoup
    call FF_VL_Place('E00O', "head", 34.0, 1.00) // Shadow
    call FF_VL_Place('O000', "overhead", -30.0, 0.94) // Ravage
    call FF_VL_Place('N00Z', "head", 26.0, 0.82) // Tinker
    call FF_VL_Place('N01L', "head", 23.0, 0.88) // Shadow Shifter
    call FF_VL_Place('N01D', "head", 40.0, 1.18) // Firelord
    call FF_VL_Place('H00K', "head", 34.0, 0.94) // Halpmeh
    call FF_VL_Place('E00V', "head", 36.0, 1.06) // Angel Of Doom
    call FF_VL_Place('H00T', "head", 18.0, 0.88) // Strongest Man Ever
    call FF_VL_Place('N00C', "head", 31.0, 1.12) // Sea Witch Naga
    call FF_VL_Place('O00I', "head", 34.0, 1.41) // Elemental Spirit
    call FF_VL_Place('N05H', "head", 22.0, 0.76) // Dark Ranger Black Arrow
    call FF_VL_Place('N00D', "head", 18.0, 1.06) // Beastmaster
    call FF_VL_Place('N00N', "head", 24.0, 0.94) // Cattlebruiser
    call FF_VL_Place('H02E', "overhead", -5.0, 1.00) // The Summoner
    call FF_VL_Place('H02D', "head", 22.0, 0.76) // Ranger
    call FF_VL_Place('H01B', "head", 34.0, 0.94) // Warrior Mage
    call FF_VL_Place('H01I', "head", 17.0, 0.82) // Jaina
    call FF_VL_PlaceFront('H01H', "overhead", -12.0, 1.06) // Hydralisk
    call FF_VL_Place('N027', "head", 19.0, 0.82) // Mad Wizard
    call FF_VL_Place('N02O', "head", 32.0, 1.06) // Myrmidon Warrior
    call FF_VL_Place('H02C', "head", 40.0, 0.88) // Thrall
    call FF_VL_Place('O00G', "head", 27.0, 0.94) // Blooddancer
    call FF_VL_Place('H02J', "head", 42.0, 1.18) // Pander Prospero
    call FF_VL_Place('H01U', "head", 20.0, 0.76) // Expohate
    call FF_VL_Place('H02R', "head", 23.0, 1.00) // W A R L O C K
    call FF_VL_Place('H02G', "head", 22.0, 0.94) // Pirate
    call FF_VL_Place('H02Z', "head", 30.0, 0.76) // Tactician
    call FF_VL_Place('H02I', "head", 37.0, 1.18) // Yeti
    call FF_VL_Place('H036', "head", 31.0, 0.76) // Soviet Sniper
    call FF_VL_Place('O00O', "head", 7.0, 0.76) // Lawyer
    call FF_VL_Place('O00T', "head", 22.0, 0.76) // Reptile
    call FF_VL_Place('H01F', "head", 18.0, 0.82) // Footgirl
    call FF_VL_Place('E00P', "head", 24.0, 0.76) // Ship S Doctor
    call FF_VL_Place('N035', "head", 35.0, 0.88) // Architect
    call FF_VL_Place('N03B', "head", 10.0, 0.76) // Wheelchair Warlock
    call FF_VL_Place('H03I', "head", 21.0, 0.82) // Dragon Tamer
    call FF_VL_Place('N03J', "head", 20.0, 1.00) // The Nook
    call FF_VL_Place('H03N', "head", 26.0, 0.76) // Wooj
    call FF_VL_Place('H01R', "head", 18.0, 0.76) // Dark Necromancer
    call FF_VL_Place('H03Q', "head", 17.0, 0.71) // Man S Best Friend
    call FF_VL_Place('U00F', "head", 92.0, 3.41) // Santa
    call FF_VL_Place('O00X', "head", 20.0, 0.94) // Shere Khan
    call FF_VL_Place('N00H', "head", 24.0, 1.12) // Sylvanus
    call FF_VL_Place('H03U', "head", 13.0, 0.76) // Archangel
    call FF_VL_Place('H048', "head", 28.0, 1.00) // Thor
    call FF_VL_Place('O010', "head", 17.0, 0.88) // Dark Sorceress
    call FF_VL_Place('E00Y', "head", 31.0, 1.18) // Drunken Templar
    call FF_VL_Place('E00Z', "head", 21.0, 0.94) // Akama
    call FF_VL_Place('H015', "head", 25.0, 1.12) // Corruptor
    call FF_VL_Place('E010', "head", 16.0, 0.82) // The Guard
    call FF_VL_Place('H04T', "head", 22.0, 1.18) // Zeus
    call FF_VL_Place('U00R', "head", 20.0, 1.18) // Reaper
    call FF_VL_Place('O016', "head", 27.0, 1.12) // Troll Hero
    call FF_VL_Place('E011', "head", 17.0, 0.76) // Ratling Gunner
    call FF_VL_Place('E018', "head", 15.0, 1.12) // Shredder
    call FF_VL_Place('H04U', "head", 14.0, 0.94) // Medivh
    call FF_VL_Place('H04W', "head", 24.0, 1.00) // Deadeye
    call FF_VL_Place('H04X', "head", 23.0, 0.94) // Nerubian Queen
    call FF_VL_Place('H04Y', "head", 74.0, 0.94) // Witch Doctor
    call FF_VL_PlaceFront('H04F', "overhead", -22.0, 0.94) // Chieftan S Companion
    call FF_VL_Place('O01L', "head", 52.0, 1.53) // Sea Giant
    call FF_VL_Place('H043', "head", 16.0, 1.18) // Guardian
    call FF_VL_Place('H02W', "head", 30.0, 0.76) // Da Killa
    call FF_VL_Place('E000', "head alternate", 25.0, 1.18) // Demon Hunter Demon Form Lv2
    call FF_VL_Place('E001', "head alternate", 25.0, 1.18) // Demon Hunter Demon Form Lv3
    call FF_VL_Place('E009', "head alternate", 25.0, 1.18) // Demon Hunter Demon Form Lv1
    call FF_VL_Place('E00J', "head alternate", 25.0, 1.18) // Fox Demon Form Lv1
    call FF_VL_Place('E00K', "head alternate", 25.0, 1.18) // Fox Demon Form Lv2
    call FF_VL_Place('E00L', "head alternate", 25.0, 1.18) // Fox Demon Form Lv3
    call FF_VL_Place('H00E', "head", 34.0, 0.94) // Halpmeh Ethereal Form
    call FF_VL_Place('N017', "head alternate", 22.0, 1.18) // Tinker
    call FF_VL_Place('N018', "head alternate", 22.0, 1.18) // Tinker
    call FF_VL_Place('N01G', "head", 24.0, 1.18) // Alchemist Morph Level 4
    call FF_VL_Place('N01H', "head", 24.0, 1.18) // Alchemist Morph Level 5
    call FF_VL_Place('N01I', "head", 24.0, 1.18) // Alchemist Morph Level 6
    call FF_VL_Place('Edmm', "head alternate", 25.0, 1.18) // Herodemonhunter
    call FF_VL_Place('Nrob', "head alternate", 22.0, 1.18) // Herotinker
    call FF_VL_Place('Nalm', "head", 24.0, 1.18) // Herogoblinalchemist
    call FF_VL_Place('Nal2', "head", 24.0, 1.18) // Herogoblinalchemist
    call FF_VL_Place('Nal3', "head", 24.0, 1.18) // Herogoblinalchemist
endfunction

// Whether this kind of unit wears veils: the heroes of the roster and the shapes they change into.
function FF_VL_Fits takes integer id returns boolean
    return HaveSavedReal(FF_VL_places, id, 2)
endfunction

// The number a unit's veil is kept under, or FF_VL_count when it wears none.
function FF_VL_Find takes unit u returns integer
    local integer i = 0
    loop
        exitwhen i >= FF_VL_count or FF_VL_unit[i] == u
        set i = i + 1
    endloop
    return i
endfunction

function FF_VL_TakeOff takes integer i returns nothing
    call DestroyEffect(FF_VL_veil[i])
    set FF_VL_count = FF_VL_count - 1
    set FF_VL_unit[i] = FF_VL_unit[FF_VL_count]
    set FF_VL_type[i] = FF_VL_type[FF_VL_count]
    set FF_VL_worn[i] = FF_VL_worn[FF_VL_count]
    set FF_VL_veil[i] = FF_VL_veil[FF_VL_count]
    set FF_VL_unit[FF_VL_count] = null
    set FF_VL_veil[FF_VL_count] = null
endfunction

// Dresses a hero as its owner wants it; does nothing when that is nothing or the hero wears a veil already.
function FF_VL_PutOn takes unit u returns nothing
    local integer id = GetUnitTypeId(u)
    local integer look = FF_SK_LookOf(u, FF_SK_VEILS)
    if look == 0 or not FF_VL_Fits(id) or FF_VL_Find(u) < FF_VL_count then
        return
    endif
    set FF_VL_unit[FF_VL_count] = u
    set FF_VL_type[FF_VL_count] = id
    set FF_VL_worn[FF_VL_count] = look
    set FF_VL_veil[FF_VL_count] = AddSpecialEffectTarget(FF_VL_Model(u), u, LoadStr(FF_VL_places, id, 0))
    call BlzSetSpecialEffectScale(FF_VL_veil[FF_VL_count], LoadReal(FF_VL_places, id, 2))
    set FF_VL_count = FF_VL_count + 1
endfunction

function FF_VL_IsHero takes nothing returns boolean
    return FF_VL_Fits(GetUnitTypeId(GetFilterUnit()))
endfunction

function FF_VL_PutOnEnum takes nothing returns nothing
    call FF_VL_PutOn(GetEnumUnit())
endfunction

// Takes off the veils of units that are gone or have another shape, owner or look, and dresses every hero without one, also
// those on the winners' hill.
function FF_VL_Refresh takes nothing returns nothing
    local integer i = FF_VL_count - 1
    loop
        exitwhen i < 0
        if GetUnitTypeId(FF_VL_unit[i]) != FF_VL_type[i] or FF_SK_LookOf(FF_VL_unit[i], FF_SK_VEILS) != FF_VL_worn[i] then
            call FF_VL_TakeOff(i)
        endif
        set i = i - 1
    endloop
    set i = 0
    loop
        exitwhen i >= 12
        if FF_SK_Wears(i + 1, FF_SK_VEILS) then
            call GroupEnumUnitsOfPlayer(FF_VL_found, Player(i), Filter(function FF_VL_IsHero))
            call ForGroup(FF_VL_found, function FF_VL_PutOnEnum)
        endif
        set i = i + 1
    endloop
    set i = 0
    loop
        exitwhen i >= FF_WN_count
        call FF_VL_PutOn(FF_WN_hero[i])
        set i = i + 1
    endloop
endfunction

// An illusion is dressed in the moment it appears.
function FF_VL_OnSummon takes nothing returns nothing
    call FF_VL_PutOn(GetSummonedUnit())
endfunction

// After the list of skins and the players' choices.
function FF_VL_Init takes nothing returns nothing
    local trigger summons = CreateTrigger()
    set FF_VL_places = InitHashtable()
    set FF_VL_found = CreateGroup()
    call FF_VL_Styles()
    call FF_VL_Places()
    call TriggerRegisterAnyUnitEventBJ(summons, EVENT_PLAYER_UNIT_SUMMON)
    call TriggerAddAction(summons, function FF_VL_OnSummon)
    call TimerStart(CreateTimer(), FF_VL_TICK, true, function FF_VL_Refresh)
    set summons = null
endfunction
