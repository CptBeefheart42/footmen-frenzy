// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the heroes' own skins in a file on the player's computer, and on
// their way to every game.
//
//   ff-skins.txt      FFK1;<hero's unit code>=<number>|<number>...;...      (docs/settings-format.md)
//
// The numbers stand in the order of the kinds (FF_SK_Kinds). A hero without a row wears the choice for all heroes. Maps of
// different releases share the file: a hero or a kind this map does not know goes back into it with the next save.
//
// The same rows travel to every game, "<hero>=" for a hero that lost its set. What is in FF_SF_ variables is this
// player's own and differs from computer to computer; what counts in the game is in 52c-skins-choice.j.

globals
    constant string FF_SF_FILE = "ff-skins.txt"
    constant string FF_SF_MARK = "FFK1"
    constant string FF_SF_PREFIX = "ffskin"
    // a message holds 255 characters
    constant integer FF_SF_MESSAGE = 240
    // by hero: the numbers chosen in this game, and those the file holds; "" for none. They differ only in debug mode.
    string array FF_SF_now
    string array FF_SF_kept
    // the rows of other releases, each with its leading ";"
    string FF_SF_others = ""
    string FF_SF_saved = ""
    boolean FF_SF_lookAgain = false
endglobals

// Whether `numbers` is a list of skin numbers: "2|0|14".
function FF_SF_Valid takes string numbers returns boolean
    local integer i = 0
    local string part
    loop
        set part = FF_SC_Part(numbers, i)
        exitwhen part == ""
        if not FF_SO_InRange(part, 0, FF_SK_NUMBERS - 1) then
            return false
        endif
        set i = i + 1
    endloop
    return i > 0 and StringLength(numbers) < 60
endfunction

// One row of the file. A choice the player made in this game stays.
function FF_SF_TakeRow takes string row returns nothing
    local integer equals = FF_SO_Where(row, "=", 0)
    local string numbers = SubString(row, equals + 1, StringLength(row))
    local integer hero = 0
    if equals < 1 or not FF_SS_Plain(row) then
        return
    endif
    if FF_SF_Valid(numbers) then
        set hero = FF_SK_HeroNamed(SubString(row, 0, equals))
    endif
    if hero == 0 then
        set FF_SF_others = FF_SF_others + ";" + row
    elseif FF_SF_kept[hero] == "" then
        set FF_SF_kept[hero] = numbers
        set FF_SF_now[hero] = numbers
    endif
endfunction

function FF_SF_Load takes nothing returns nothing
    local string data = FileIO_Read(FF_SF_FILE)
    local integer from = StringLength(FF_SF_MARK) + 1
    local integer till
    set FF_SF_others = ""
    set FF_SF_lookAgain = data == null or data == ""
    if FF_SF_lookAgain or SubString(data + ";", 0, from) != FF_SF_MARK + ";" then
        return
    endif
    loop
        exitwhen from >= StringLength(data)
        set till = FF_SO_Where(data, ";", from)
        if till < 0 then
            set till = StringLength(data)
        endif
        call FF_SF_TakeRow(SubString(data, from, till))
        set from = till + 1
    endloop
endfunction

// What the file has to hold: every hero with its own set, then the rows of other releases when they fit.
function FF_SF_Text takes nothing returns string
    local string text = FF_SF_MARK
    local integer hero = 1
    loop
        exitwhen hero > FF_SK_heroes
        if FF_SF_kept[hero] != "" then
            set text = text + ";" + FF_SK_heroCode[hero] + "=" + FF_SF_kept[hero]
        endif
        set hero = hero + 1
    endloop
    if StringLength(text) + StringLength(FF_SF_others) > FF_SS_ROOM then
        return text
    endif
    return text + FF_SF_others
endfunction

// Writes the file when it changed; runs together with the settings' files (FF_SS_saving).
function FF_SF_Save takes nothing returns nothing
    local string text = FF_SF_Text()
    if text == FF_SF_saved then
        return
    endif
    if FF_SF_lookAgain then
        call FF_SF_Load()
        set FF_SF_lookAgain = false
        set text = FF_SF_Text()
    endif
    call FileIO_Write(FF_SF_FILE, text)
    set FF_SF_saved = text
endfunction

// Sends the sets out of the file, as many in one message as it holds.
function FF_SF_SendAll takes nothing returns nothing
    local string message = ""
    local integer hero = 1
    loop
        exitwhen hero > FF_SK_heroes
        if FF_SF_now[hero] != "" then
            if StringLength(message) + StringLength(FF_SF_now[hero]) + 6 > FF_SF_MESSAGE then
                call BlzSendSyncData(FF_SF_PREFIX, message)
                set message = ""
            endif
            set message = message + FF_SK_heroCode[hero] + "=" + FF_SF_now[hero] + ";"
        endif
        set hero = hero + 1
    endloop
    if message != "" then
        call BlzSendSyncData(FF_SF_PREFIX, message)
    endif
endfunction

// One hero's row has reached every game.
function FF_SF_ReceiveRow takes integer slot, string row returns nothing
    local integer equals = FF_SO_Where(row, "=", 0)
    local string numbers = SubString(row, equals + 1, StringLength(row))
    local integer hero = 0
    if equals > 0 then
        set hero = FF_SK_HeroNamed(SubString(row, 0, equals))
    endif
    if hero > 0 and equals + 1 == StringLength(row) then
        call FF_SK_DropOwn(slot, hero)
    elseif hero > 0 and FF_SF_Valid(numbers) then
        call FF_SK_TakeOwn(slot, hero, numbers)
    endif
endfunction

function FF_SF_OnReceive takes nothing returns nothing
    local string data = BlzGetTriggerSyncData() + ";"
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer from = 0
    local integer till = FF_SO_Where(data, ";", 0)
    loop
        exitwhen till < 0
        call FF_SF_ReceiveRow(slot, SubString(data, from, till))
        set from = till + 1
        set till = FF_SO_Where(data, ";", from)
    endloop
    call FF_SK_Tell(slot)
endfunction

// The numbers of this player's hero with skin `skin` instead of the one of its kind. A hero without a set starts with
// what it wears by the choice for all.
function FF_SF_With takes integer hero, integer skin returns string
    local string before = FF_SF_now[hero]
    local string numbers = ""
    local string part
    local integer kind = 1
    loop
        set part = FF_SC_Part(before, kind - 1)
        if kind == FF_SK_kind[skin] then
            set part = I2S(FF_SK_number[skin])
        elseif before == "" and kind <= FF_SK_kinds then
            set part = I2S(FF_SK_Chosen(GetPlayerId(GetLocalPlayer()) + 1, 0, kind))
        elseif part == "" and kind <= FF_SK_kinds then
            set part = "0"
        endif
        exitwhen part == ""
        if kind > 1 then
            set numbers = numbers + "|"
        endif
        set numbers = numbers + part
        set kind = kind + 1
    endloop
    return numbers
endfunction

// Gives a hero of the player at this computer these numbers, "" for the choice for all heroes. What somebody chooses in
// debug mode is not saved: they may not own it.
function FF_SF_Set takes integer hero, string numbers returns nothing
    set FF_SF_now[hero] = numbers
    if not FF_DBG_on then
        set FF_SF_kept[hero] = numbers
        call FF_SS_Changed()
    endif
    call BlzSendSyncData(FF_SF_PREFIX, FF_SK_heroCode[hero] + "=" + numbers)
endfunction

// The player at this computer wears skin `skin` from now on: with hero `hero`, or with all heroes (0).
function FF_SF_Choose takes integer hero, integer skin returns nothing
    local integer option = FF_SK_kindOption[FF_SK_kind[skin]]
    if hero > 0 then
        call FF_SF_Set(hero, FF_SF_With(hero, skin))
    elseif FF_DBG_on then
        call FF_SH_Send(option, I2S(FF_SK_number[skin]))
    else
        call FF_SH_Set(option, I2S(FF_SK_number[skin]))
    endif
endfunction

// ForForce gives the file a script budget of its own: it is read letter by letter.
function FF_SF_Init takes nothing returns nothing
    local integer hero = 1
    loop
        exitwhen hero > FF_SK_heroes
        set FF_SF_now[hero] = ""
        set FF_SF_kept[hero] = ""
        set hero = hero + 1
    endloop
    call FF_SK_Receive(FF_SF_PREFIX, function FF_SF_OnReceive)
    call ForForce(bj_FORCE_PLAYER[0], function FF_SF_Load)
    set FF_SF_saved = FF_SF_Text()
    call TriggerAddAction(FF_SS_saving, function FF_SF_Save)
    call ForForce(bj_FORCE_PLAYER[0], function FF_SF_SendAll)
endfunction
