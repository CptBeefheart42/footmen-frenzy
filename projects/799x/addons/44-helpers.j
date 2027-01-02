// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): small helpers for the map's own addons: finding parts of a text,
// hearing messages between the players' games, telling people from computers and bots, and giving the keyboard back.

// Where `part` starts in `text`, looking from `start` on (0 is the first letter); -1 when it is not there.
function FF_Text_Find takes string text, string part, integer start returns integer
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

// Where the piece of `text` that starts at `from` ends: at the next `mark`, or with the text.
function FF_Text_End takes string text, string mark, integer from returns integer
    local integer till = FF_Text_Find(text, mark, from)
    if till < 0 then
        return StringLength(text)
    endif
    return till
endfunction

// Piece `n` (0 first) of a text "a|b|c"; empty past the last one.
function FF_Text_Part takes string text, integer n returns string
    local integer from = 0
    loop
        exitwhen n == 0 or from > StringLength(text)
        set from = FF_Text_End(text, "|", from) + 1
        set n = n - 1
    endloop
    if from >= StringLength(text) then
        return ""
    endif
    return SubString(text, from, FF_Text_End(text, "|", from))
endfunction

// Runs `action` in every game when a message with this prefix comes from any slot (BlzSendSyncData).
function FF_OnMessage takes string prefix, code action returns nothing
    local trigger t = CreateTrigger()
    local integer i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call BlzTriggerRegisterPlayerSyncEvent(t, Player(i), prefix, false)
        set i = i + 1
    endloop
    call TriggerAddAction(t, action)
    set t = null
endfunction

// Whether a person or one of the league's bots plays in a slot, not a computer and nobody who left.
function FF_IsConnected takes player p returns boolean
    return GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING
endfunction

// The same without the bots.
function FF_IsPerson takes player p returns boolean
    return FF_IsConnected(p) and not FF_IsBotName(GetPlayerName(p))
endfunction

// A clicked button keeps the keyboard, and the game's hotkeys stop; switching it off and on gives the keyboard back.
function FF_ReleaseKeys takes framehandle f returns nothing
    if BlzFrameGetEnable(f) then
        call BlzFrameSetEnable(f, false)
        call BlzFrameSetEnable(f, true)
    endif
endfunction
