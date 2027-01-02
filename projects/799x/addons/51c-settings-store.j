// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the players' settings in files on their own computers.
//
// Two files in CustomMapData, which a new map version leaves alone:
//   ff-settings.txt   FFS1;<name>=<value>;<name>=<value>...   every option the player changed (docs/settings-format.md)
//   ff-config.txt     <zoom>|K1<ten key numbers>              the zoom and the ten hero keys
//
// Maps of different releases share the files. So a name or a value this map does not know changes nothing else, and goes
// back into the file when it saves. Nothing is written until the player changes something.
// Everything here happens on the player's own computer alone. Only 52d-skins-store.j has a file of its own.

globals
    constant string FF_SS_FILE = "ff-settings.txt"
    constant string FF_SS_MARK = "FFS1"
    constant string FF_SS_KEYS_MARK = "K1"
    // FileIO keeps 10 pieces of 200 characters and loses the rest
    constant integer FF_SS_ROOM = 2000
    // the rows of other releases, each with its leading ";"
    string FF_SS_others = ""
    // a value of the file this map does not allow: kept for the release that knows it until the player changes the option
    string array FF_SS_kept
    // the file could not be read, or there is none yet: look once more before the first save
    boolean FF_SS_lookAgain = false
    // what the two files hold
    string FF_SS_saved = ""
    string FF_SS_savedKeys = ""
    // half seconds until the next save; 0 when nothing waits
    integer FF_SS_wait = 0
    // runs with every save, for files of other parts of the map
    trigger FF_SS_saving = null
endglobals

// Whether `text` has no quote and no backslash, which would break the file.
function FF_SS_Plain takes string text returns boolean
    local integer i = 0
    local string c
    loop
        exitwhen i >= StringLength(text)
        set c = SubString(text, i, i + 1)
        if c == "\"" or c == "\\" then
            return false
        endif
        set i = i + 1
    endloop
    return i > 0
endfunction

// One row of the file. A choice the player made in this game stays; a value that is not allowed counts for nothing.
function FF_SS_TakeRow takes string row returns nothing
    local integer equals = FF_SO_Where(row, "=", 0)
    local string name = SubString(row, 0, equals)
    local string value = SubString(row, equals + 1, StringLength(row))
    local integer option
    if equals < 1 or not FF_SS_Plain(name) or not FF_SS_Plain(value) then
        return
    endif
    set option = FF_SO_Find(name)
    if option == 0 then
        set FF_SS_others = FF_SS_others + ";" + row
    elseif FF_SO_mine[option] != FF_SO_standard[option] then
        return
    elseif FF_SO_Valid(option, value) then
        set FF_SO_mine[option] = value
    else
        set FF_SS_kept[option] = value
    endif
endfunction

// Reads ff-settings.txt. Without a readable file every option keeps its value.
function FF_SS_Load takes nothing returns nothing
    local string data = FileIO_Read(FF_SS_FILE)
    local integer from = StringLength(FF_SS_MARK) + 1
    local integer till
    set FF_SS_others = ""
    set FF_SS_lookAgain = data == null or data == ""
    if FF_SS_lookAgain or SubString(data + ";", 0, from) != FF_SS_MARK + ";" then
        return
    endif
    loop
        exitwhen from >= StringLength(data)
        set till = FF_SO_Where(data, ";", from)
        if till < 0 then
            set till = StringLength(data)
        endif
        call FF_SS_TakeRow(SubString(data, from, till))
        set from = till + 1
    endloop
endfunction

// Reads the ten hero keys out of ff-config.txt; without the page "Hotkeys" they stay in the file and do nothing.
function FF_SS_LoadKeys takes nothing returns nothing
    local string data = FF_ConfigRead(true)
    local integer i = 0
    local integer number
    if not FF_SO_HotkeysOn() or StringLength(data) != 2 + 3 * FF_SO_HERO_KEY_COUNT or SubString(data, 0, 2) != FF_SS_KEYS_MARK then
        return
    endif
    loop
        exitwhen i == FF_SO_HERO_KEY_COUNT
        set number = S2I(SubString(data, 2 + 3 * i, 5 + 3 * i))
        if FF_KN_Known(number) and FF_SO_mine[FF_SO_HERO_KEYS + i] == FF_KN_NONE then
            set FF_SO_mine[FF_SO_HERO_KEYS + i] = FF_KN_Name(number)
        endif
        set i = i + 1
    endloop
endfunction

// Whether an option is one of the ten hero keys, which ff-config.txt holds.
function FF_SS_IsHeroKey takes integer option returns boolean
    return option >= FF_SO_HERO_KEYS and option < FF_SO_HERO_KEYS + FF_SO_HERO_KEY_COUNT
endfunction

// `text` with the rows of other releases that fit into the file, the first ones first.
function FF_SS_WithOthers takes string text returns string
    local integer from = 0
    local integer till
    loop
        exitwhen from >= StringLength(FF_SS_others)
        set till = FF_SO_Where(FF_SS_others, ";", from + 1)
        if till < 0 then
            set till = StringLength(FF_SS_others)
        endif
        exitwhen StringLength(text) + till - from > FF_SS_ROOM
        set text = text + SubString(FF_SS_others, from, till)
        set from = till
    endloop
    return text
endfunction

// What ff-settings.txt has to hold: the options that differ from their standard value, then the rows of other releases as
// far as they fit.
function FF_SS_Text takes nothing returns string
    local string text = FF_SS_MARK
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SS_IsHeroKey(option) then
            set option = option + FF_SO_HERO_KEY_COUNT - 1
        elseif FF_SO_mine[option] != FF_SO_standard[option] then
            set text = text + ";" + FF_SO_name[option] + "=" + FF_SO_mine[option]
        elseif FF_SS_kept[option] != null then
            set text = text + ";" + FF_SO_name[option] + "=" + FF_SS_kept[option]
        endif
        set option = option + 1
    endloop
    return FF_SS_WithOthers(text)
endfunction

// What the hero key half of ff-config.txt has to hold.
function FF_SS_KeysText takes nothing returns string
    local string text = FF_SS_KEYS_MARK
    local integer i = 0
    loop
        exitwhen i == FF_SO_HERO_KEY_COUNT
        set text = text + SubString(I2S(1000 + FF_KN_Code(FF_SO_mine[FF_SO_HERO_KEYS + i])), 1, 4)
        set i = i + 1
    endloop
    return text
endfunction

// Writes the files that changed.
function FF_SS_Save takes nothing returns nothing
    local string text
    if FF_SS_lookAgain then
        call FF_SS_Load()
        set FF_SS_lookAgain = false
    endif
    set text = FF_SS_Text()
    if text != FF_SS_saved then
        call FileIO_Write(FF_SS_FILE, text)
        set FF_SS_saved = text
    endif
    if FF_ConfigKeysSeen == "" then
        call FF_SS_LoadKeys()
    endif
    set text = FF_SS_KeysText()
    if text != FF_SS_savedKeys then
        call FF_ConfigSave(true, text)
        set FF_SS_savedKeys = text
    endif
    call TriggerExecute(FF_SS_saving)
endfunction

// Saves about a second after the last change, so a player trying things out writes one file, not many.
function FF_SS_Changed takes nothing returns nothing
    set FF_SS_wait = 2
endfunction

function FF_SS_Tick takes nothing returns nothing
    if FF_SS_wait > 0 then
        set FF_SS_wait = FF_SS_wait - 1
        if FF_SS_wait == 0 then
            call FF_SS_Save()
        endif
    endif
endfunction

// Loads saved keys when hotkeys are switched on mid-game (e.g. in -debug mode).
function FF_SS_EnableKeys takes nothing returns nothing
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SO_values[option] == FF_SO_ANY_KEY and FF_SS_kept[option] != null and FF_SO_Valid(option, FF_SS_kept[option]) then
            set FF_SO_mine[option] = FF_SS_kept[option]
            set FF_SS_kept[option] = null
        endif
        set option = option + 1
    endloop
    call ForForce(bj_FORCE_PLAYER[0], function FF_SS_LoadKeys)
    set FF_SS_saved = FF_SS_Text()
    set FF_SS_savedKeys = FF_SS_KeysText()
endfunction

// ForForce gives each file a script budget of its own: they are read letter by letter.
function FF_SS_Init takes nothing returns nothing
    set FF_SS_saving = CreateTrigger()
    call ForForce(bj_FORCE_PLAYER[0], function FF_SS_Load)
    call ForForce(bj_FORCE_PLAYER[0], function FF_SS_LoadKeys)
    set FF_SS_saved = FF_SS_Text()
    set FF_SS_savedKeys = FF_SS_KeysText()
    call TimerStart(CreateTimer(), 0.50, true, function FF_SS_Tick)
endfunction
