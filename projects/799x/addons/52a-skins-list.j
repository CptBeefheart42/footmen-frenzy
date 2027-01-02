// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the skins of the shop, and who owns them. Skins are only for show.
//
// A skin is one line in FF_SK_Skins, a group of people one line in FF_SK_Groups; no other file knows a skin or a group by
// name. Who is in a group comes from the list of owners the build writes into the map (07-skin-owners.j).
// A new kind of skin (veils are one) is one line in FF_SK_Kinds, one option in 51b-settings-options.j, and a file that
// draws it (52e-skins-veils.j for veils). docs/skins.md shows how.

globals
    constant integer FF_SK_MAX = 512
    // a skin's number is below this
    constant integer FF_SK_NUMBERS = 100
    integer FF_SK_VEILS = 0
    integer FF_SK_kinds = 0
    string array FF_SK_kindName
    // the option that keeps the choice for all heroes: the skin's number within its kind, 0 for none
    integer array FF_SK_kindOption
    integer FF_SK_count = 0
    integer array FF_SK_kind
    integer array FF_SK_number
    string array FF_SK_name
    string array FF_SK_picture
    // the group of people it is for; 0: everybody; FF_SK_LATER: not in the shop yet, no player sees it
    integer array FF_SK_group
    constant integer FF_SK_LATER = -1
    // which skin has a number, at kind * FF_SK_NUMBERS + number
    integer array FF_SK_at
    integer FF_SK_MAP_TEAM = 0
    integer FF_SK_SEASON_WINNER = 0
    integer FF_SK_CHAMPION_3 = 0
    integer FF_SK_groups = 0
    string array FF_SK_groupKey
    string array FF_SK_groupName
    // a group nobody can get into by playing: only its own people see its skins in the shop
    boolean array FF_SK_closed
    integer FF_SK_slot = 0
    // whether the player of slot s (1-24) owns skin k, at s * FF_SK_MAX + k; the same on every computer
    boolean array FF_SK_owns
endglobals

function FF_SK_Kind takes string name, integer option returns integer
    set FF_SK_kinds = FF_SK_kinds + 1
    set FF_SK_kindName[FF_SK_kinds] = name
    set FF_SK_kindOption[FF_SK_kinds] = option
    return FF_SK_kinds
endfunction

// Adds a skin. `number` is what the player's file keeps: it never changes, and the one of a removed skin stays unused.
function FF_SK_Skin takes integer kind, integer number, string name, string picture, integer group returns nothing
    set FF_SK_count = FF_SK_count + 1
    set FF_SK_kind[FF_SK_count] = kind
    set FF_SK_number[FF_SK_count] = number
    set FF_SK_name[FF_SK_count] = name
    set FF_SK_picture[FF_SK_count] = picture
    set FF_SK_group[FF_SK_count] = group
    set FF_SK_at[kind * FF_SK_NUMBERS + number] = FF_SK_count
endfunction

// A veil; its number is its style in 52e-skins-veils.j.
function FF_SK_Veil takes integer style, string name, string picture, integer group returns nothing
    call FF_SK_Skin(FF_SK_VEILS, style, name, "war3mapImported\\" + picture + ".blp", group)
endfunction

// A group of people skins are for: its key in the list of owners, and its name in the shop.
function FF_SK_Group takes string key, string name returns integer
    set FF_SK_groups = FF_SK_groups + 1
    set FF_SK_groupKey[FF_SK_groups] = key
    set FF_SK_groupName[FF_SK_groups] = name
    return FF_SK_groups
endfunction

// Gives the player of slot `slot` (1-24) the skins of the group with this key.
function FF_SK_Give takes integer slot, string key returns nothing
    local integer skin = 1
    loop
        exitwhen skin > FF_SK_count
        if FF_SK_group[skin] > 0 and FF_SK_groupKey[FF_SK_group[skin]] == key then
            set FF_SK_owns[slot * FF_SK_MAX + skin] = true
        endif
        set skin = skin + 1
    endloop
endfunction

// Gives the player of slot FF_SK_slot what the list of owners says. Battletags are the same in upper and lower case.
function FF_SK_GiveOwned takes nothing returns nothing
    local string name = StringCase(GetPlayerName(Player(FF_SK_slot - 1)), false)
    local integer i = 1
    loop
        exitwhen i > FF_OW_COUNT
        if FF_EndsWith(name, StringCase(FF_OW_battletag[i], false)) then
            call FF_SK_Give(FF_SK_slot, FF_OW_group[i])
        endif
        set i = i + 1
    endloop
endfunction

// The kinds in the order of the window. A player's file keeps a hero's skins in this order too, so a new kind goes to the
// end.
function FF_SK_Kinds takes nothing returns nothing
    set FF_SK_VEILS = FF_SK_Kind("Veil", FF_SO_SKIN_VEIL)
endfunction

// The groups; the league's database knows them by the same keys.
function FF_SK_Groups takes nothing returns nothing
    set FF_SK_MAP_TEAM = FF_SK_Group("map_team", "Map team")
    set FF_SK_closed[FF_SK_MAP_TEAM] = true
    set FF_SK_SEASON_WINNER = FF_SK_Group("season_winner", "Season winner")
    set FF_SK_CHAMPION_3 = FF_SK_Group("champion_3", "Champion rank 3")
endfunction

// The skins, in the order of the shop. Each kind starts with number 0, its "nothing".
function FF_SK_Skins takes nothing returns nothing
    call FF_SK_Skin(FF_SK_VEILS, 0, "No veil", "ReplaceableTextures\\CommandButtons\\BTNCancel.blp", 0)
    call FF_SK_Veil(1, "Halo", "ffskinhalo", FF_SK_CHAMPION_3)
    call FF_SK_Veil(2, "Holy Veil", "ffskinholyveil", FF_SK_MAP_TEAM)
    call FF_SK_Veil(3, "Laurel Wreath", "ffskinlaurel", FF_SK_SEASON_WINNER)
endfunction

// Each slot is a thread of its own (ForForce): the game stops a thread after a number of steps, and the list can be long.
function FF_SK_Owners takes nothing returns nothing
    call FF_OW_Init()
    set FF_SK_slot = 1
    loop
        exitwhen FF_SK_slot > 24
        call ForForce(bj_FORCE_PLAYER[0], function FF_SK_GiveOwned)
        set FF_SK_slot = FF_SK_slot + 1
    endloop
endfunction

// The skin of a kind with this number, 0 when there is none.
function FF_SK_Find takes integer kind, integer number returns integer
    if number < 0 or number >= FF_SK_NUMBERS then
        return 0
    endif
    return FF_SK_at[kind * FF_SK_NUMBERS + number]
endfunction

// Whether the player of slot `slot` may wear a skin. In debug mode everybody may wear every one.
function FF_SK_MayWear takes integer slot, integer skin returns boolean
    return skin > 0 and (FF_DBG_on or FF_SK_group[skin] == 0 or FF_SK_owns[slot * FF_SK_MAX + skin])
endfunction

// Whether the shop shows a skin to the player of slot `slot`: one they may wear, or can still earn.
function FF_SK_Listed takes integer slot, integer skin returns boolean
    return FF_SK_group[skin] != FF_SK_LATER and (not FF_SK_closed[FF_SK_group[skin]] or FF_SK_MayWear(slot, skin))
endfunction

// Fills the lists; early in the game, while every player still has the name they joined with.
function FF_SK_InitList takes nothing returns nothing
    call FF_SK_Kinds()
    call FF_SK_Groups()
    call FF_SK_Skins()
    call FF_SK_Owners()
endfunction
