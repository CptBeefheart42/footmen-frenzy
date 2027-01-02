// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the heroes that can have skins of their own.
//
// They are the heroes of the map's roster (shared/hero-numbers) that players can get, in its order, so a new hero is in
// the Skins window without a line here. A hero keeps its skins in every shape its skills turn it into (FF_SK_Shapes).
//
// Inside one game a hero is its place in this list. That place can change with the next release, so files and messages
// name a hero by its unit code ("H005").

globals
    // room for heroes, the same for every slot
    constant integer FF_SK_HEROES = 256
    integer FF_SK_heroes = 0
    integer array FF_SK_heroType
    string array FF_SK_heroCode
    // [0, unit type] and [1, hash of the code] -> the hero's place in the list
    hashtable FF_SK_heroPlace = null
endglobals

// Adds a hero; one that is in the list already stays where it is.
function FF_SK_AddHero takes integer id returns nothing
    if HaveSavedInteger(FF_SK_heroPlace, 0, id) or FF_SK_heroes == FF_SK_HEROES - 1 then
        return
    endif
    set FF_SK_heroes = FF_SK_heroes + 1
    set FF_SK_heroType[FF_SK_heroes] = id
    set FF_SK_heroCode[FF_SK_heroes] = FF_us_Id2S(id)
    call SaveInteger(FF_SK_heroPlace, 0, id, FF_SK_heroes)
    call SaveInteger(FF_SK_heroPlace, 1, StringHash(FF_SK_heroCode[FF_SK_heroes]), FF_SK_heroes)
endfunction

// The hero with this unit type, also in another shape; 0 for any other unit.
function FF_SK_HeroOf takes integer id returns integer
    return LoadInteger(FF_SK_heroPlace, 0, id)
endfunction

// The hero with this unit code, 0 when this map has none.
function FF_SK_HeroNamed takes string name returns integer
    local integer hero = LoadInteger(FF_SK_heroPlace, 1, StringHash(name))
    if hero > 0 and FF_SK_heroCode[hero] == name then
        return hero
    endif
    return 0
endfunction

// Lets a shape count as its hero.
function FF_SK_Shape takes integer shape, integer hero returns nothing
    call SaveInteger(FF_SK_heroPlace, 0, shape, FF_SK_HeroOf(hero))
endfunction

// Every shape a skill gives a hero.
function FF_SK_Shapes takes nothing returns nothing
    call FF_SK_Shape('E000', 'E00F') // Demon Hunter
    call FF_SK_Shape('E001', 'E00F')
    call FF_SK_Shape('E009', 'E00F')
    call FF_SK_Shape('Edmm', 'E00F')
    call FF_SK_Shape('E00J', 'O008') // Fox
    call FF_SK_Shape('E00K', 'O008')
    call FF_SK_Shape('E00L', 'O008')
    call FF_SK_Shape('H00E', 'H00K') // Halpmeh
    call FF_SK_Shape('N017', 'N00Z') // Tinker
    call FF_SK_Shape('N018', 'N00Z')
    call FF_SK_Shape('Nrob', 'N00Z')
    call FF_SK_Shape('N01G', 'N01C') // Alchemist
    call FF_SK_Shape('N01H', 'N01C')
    call FF_SK_Shape('N01I', 'N01C')
    call FF_SK_Shape('Nalm', 'N01C')
    call FF_SK_Shape('Nal2', 'N01C')
    call FF_SK_Shape('Nal3', 'N01C')
endfunction

function FF_SK_InitHeroes takes nothing returns nothing
    local integer i = 1
    set FF_SK_heroPlace = InitHashtable()
    loop
        exitwhen i > HeroPick_RosterSize()
        if not MF_HeroDisabled(HeroPick_RosterHero(i)) then
            call FF_SK_AddHero(HeroPick_RosterHero(i))
        endif
        set i = i + 1
    endloop
    call FF_SK_Shapes()
endfunction
