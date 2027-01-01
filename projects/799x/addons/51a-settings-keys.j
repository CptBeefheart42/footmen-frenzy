// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): names and numbers of the keys a player can choose in Settings.
//
// A key is known by three things: its number (the game's own, plus 256 with Alt held; 0 is no key), its name in the
// player's file ("Q", "Num7", "Alt-Q", "F4", "none") and the label a player reads ("Alt+Q", "Num 7").
//
// The choice: the letters and the number pad, each with and without Alt, and F2, F3 and F4. The game keeps every other
// key of the F row for itself, and Alt+F4 closes it.

globals
    constant integer FF_KN_ALT = 256
    constant integer FF_KN_A = 65
    constant integer FF_KN_NUM0 = 96
    constant integer FF_KN_F2 = 113
    constant string FF_KN_LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    constant string FF_KN_DIGITS = "0123456789"
    constant string FF_KN_NONE = "none"
endglobals

// Where the one character `c` stands in `text` (0 first), -1 when it is not there.
function FF_KN_Place takes string text, string c returns integer
    local integer i = 0
    loop
        exitwhen i >= StringLength(text)
        if SubString(text, i, i + 1) == c then
            return i
        endif
        set i = i + 1
    endloop
    return -1
endfunction

// Whether a player can choose the key with this number.
function FF_KN_Known takes integer number returns boolean
    local integer key = number
    if number >= FF_KN_F2 and number <= FF_KN_F2 + 2 then
        return true
    elseif number >= FF_KN_ALT then
        set key = number - FF_KN_ALT
    endif
    return (key >= FF_KN_A and key < FF_KN_A + 26) or (key >= FF_KN_NUM0 and key < FF_KN_NUM0 + 10)
endfunction

// The number of the key called `name` in a file, 0 for "none", -1 for anything that is no key.
function FF_KN_Code takes string name returns integer
    local string key = name
    local integer alt = 0
    local integer n
    if name == FF_KN_NONE then
        return 0
    elseif SubString(name, 0, 4) == "Alt-" then
        set key = SubString(name, 4, StringLength(name))
        set alt = FF_KN_ALT
    endif
    if StringLength(key) == 1 then
        set n = FF_KN_Place(FF_KN_LETTERS, key)
        if n >= 0 then
            return FF_KN_A + n + alt
        endif
    elseif StringLength(key) == 4 and SubString(key, 0, 3) == "Num" then
        set n = FF_KN_Place(FF_KN_DIGITS, SubString(key, 3, 4))
        if n >= 0 then
            return FF_KN_NUM0 + n + alt
        endif
    elseif StringLength(key) == 2 and SubString(key, 0, 1) == "F" and alt == 0 then
        set n = FF_KN_Place("234", SubString(key, 1, 2))
        if n >= 0 then
            return FF_KN_F2 + n
        endif
    endif
    return -1
endfunction

// A key's text: `alt` and `num` are what stands for Alt and the number pad, `none` for no key.
function FF_KN_Text takes integer number, string alt, string num, string none returns string
    if not FF_KN_Known(number) then
        return none
    elseif number >= FF_KN_ALT then
        return alt + FF_KN_Text(number - FF_KN_ALT, alt, num, none)
    elseif number >= FF_KN_F2 then
        return "F" + I2S(number - FF_KN_F2 + 2)
    elseif number >= FF_KN_NUM0 then
        return num + I2S(number - FF_KN_NUM0)
    endif
    return SubString(FF_KN_LETTERS, number - FF_KN_A, number - FF_KN_A + 1)
endfunction

// The key's name in a file.
function FF_KN_Name takes integer number returns string
    return FF_KN_Text(number, "Alt-", "Num", FF_KN_NONE)
endfunction

// The key as a player reads it; empty for no key.
function FF_KN_Label takes integer number returns string
    return FF_KN_Text(number, "Alt+", "Num ", "")
endfunction
