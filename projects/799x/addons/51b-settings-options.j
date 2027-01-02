// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the list of the players' own settings.
//
// Every option is one line in FF_SO_Init: its name in the player's file, its standard value, the values it can have, and
// whether every player's game has to know it. docs/settings-format.md holds the same list and the rules of the file: a
// name is never renamed, reused or given a new meaning.
//
// A value is a text. "I" below is the player at this computer: FF_SO_mine holds their choices and may differ from
// computer to computer, so it must never decide anything in the game. What every player's game has to know travels to
// all of them (51e-settings-share.j) and is read with FF_SO_Of, which is the same everywhere.

globals
    // room for options; one more would end up in the next player's values (799x_settings_file.lua checks it)
    constant integer FF_SO_MAX = 256
    integer FF_SO_count = 0
    string array FF_SO_name
    string array FF_SO_standard
    string array FF_SO_values
    boolean array FF_SO_shared
    string array FF_SO_mine
    string array FF_SO_theirs
    integer FF_SO_CAMERA_OBSERVER = 0
    integer FF_SO_POOL_KEEP = 0
    integer FF_SO_POOL_MENU = 0
    integer FF_SO_VOTE_POOL = 0
    integer FF_SO_VOTE_HEROES = 0
    integer FF_SO_END_SCREEN = 0
    integer FF_SO_SKIN_VEIL = 0
    integer FF_SO_SKIN_OTHERS = 0
    integer FF_SO_KEY_CLEAR = 0
    integer FF_SO_KEY_POOL = 0
    integer FF_SO_KEY_SUMMONS = 0
    // the first of the ten hero keys: four skills, then six items (51c-settings-store.j)
    integer FF_SO_HERO_KEYS = 0
    constant integer FF_SO_HERO_KEY_COUNT = 10
    constant string FF_SO_ANY_KEY = "<key>"
endglobals

// Adds an option; returns its number. `values` is "a|b|c" for a choice of words, "0..99" for a whole number in a range,
// or FF_SO_ANY_KEY. `shared`: every player's game has to know it.
function FF_SO_Add takes string name, string standard, string values, boolean shared returns integer
    set FF_SO_count = FF_SO_count + 1
    set FF_SO_name[FF_SO_count] = name
    set FF_SO_standard[FF_SO_count] = standard
    set FF_SO_values[FF_SO_count] = values
    set FF_SO_shared[FF_SO_count] = shared
    set FF_SO_mine[FF_SO_count] = standard
    return FF_SO_count
endfunction

// The option called `name`, 0 when this map has none.
function FF_SO_Find takes string name returns integer
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SO_name[option] == name then
            return option
        endif
        set option = option + 1
    endloop
    return 0
endfunction

// Whether an option belongs to the Skins window and not to the Settings window.
function FF_SO_IsSkin takes integer option returns boolean
    return SubString(FF_SO_name[option], 0, 5) == "skin."
endfunction

// Where `part` starts in `text`, looking from `start` on; -1 when it is not there.
function FF_SO_Where takes string text, string part, integer start returns integer
    local integer size = StringLength(part)
    local integer i = start
    loop
        exitwhen i + size > StringLength(text)
        if SubString(text, i, i + size) == part then
            return i
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// Whether `value` is a whole number from `low` to `high`, written the normal way.
function FF_SO_InRange takes string value, integer low, integer high returns boolean
    local integer n = S2I(value)
    return I2S(n) == value and n >= low and n <= high
endfunction

// Whether the player's own hotkeys are active (by project.json or in -debug mode).
function FF_SO_HotkeysOn takes nothing returns boolean
    return FF_CFG_MENU_PAGES_HOTKEYS or FF_DBG_on
endfunction

// Whether an option can have this value. Without the page "Hotkeys" no key can be chosen: every key is the standard one.
function FF_SO_Valid takes integer option, string value returns boolean
    local string values = FF_SO_values[option]
    local integer dots
    if value == null or value == "" then
        return false
    elseif values == FF_SO_ANY_KEY then
        return FF_SO_HotkeysOn() and FF_KN_Code(value) >= 0
    endif
    set dots = FF_SO_Where(values, "..", 0)
    if dots >= 0 then
        return FF_SO_InRange(value, S2I(SubString(values, 0, dots)), S2I(SubString(values, dots + 2, StringLength(values))))
    endif
    return FF_SO_Where(value, "|", 0) < 0 and FF_SO_Where("|" + values + "|", "|" + value + "|", 0) >= 0
endfunction

// The value a shared option has for the player of slot `slot` (1-24): the same on every computer.
function FF_SO_Of takes integer slot, integer option returns string
    local string value = FF_SO_theirs[slot * FF_SO_MAX + option]
    if value == null then
        return FF_SO_standard[option]
    endif
    return value
endfunction

function FF_SO_Init takes nothing returns nothing
    local integer i = 1
    set FF_SO_CAMERA_OBSERVER = FF_SO_Add("camera.observer", "manual", "manual|auto", true)
    set FF_SO_POOL_KEEP = FF_SO_Add("pool.keep", "0", "0|50|150|250|500", true)
    set FF_SO_POOL_MENU = FF_SO_Add("pool.menu", "off", "off|on", true)
    set FF_SO_VOTE_POOL = FF_SO_Add("vote.pool", "ask", "ask|allow|none", true)
    set FF_SO_VOTE_HEROES = FF_SO_Add("vote.heroes", "ask", "ask|sd|ap|ar", true)
    set FF_SO_END_SCREEN = FF_SO_Add("endscreen.show", "scene", "scene|off", true)
    set FF_SO_SKIN_VEIL = FF_SO_Add("skin.veil", "0", "0..99", true)
    set FF_SO_SKIN_OTHERS = FF_SO_Add("skin.others", "on", "off|on", true)
    set FF_SO_KEY_CLEAR = FF_SO_Add("key.clear", "F2", FF_SO_ANY_KEY, false)
    set FF_SO_KEY_POOL = FF_SO_Add("key.pool", "F3", FF_SO_ANY_KEY, true)
    set FF_SO_KEY_SUMMONS = FF_SO_Add("key.summons", "F4", FF_SO_ANY_KEY, true)
    set FF_SO_HERO_KEYS = FF_SO_count + 1
    loop
        exitwhen i > 4
        call FF_SO_Add("hero.skill" + I2S(i), FF_KN_NONE, FF_SO_ANY_KEY, false)
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > 6
        call FF_SO_Add("hero.item" + I2S(i), FF_KN_NONE, FF_SO_ANY_KEY, false)
        set i = i + 1
    endloop
endfunction
