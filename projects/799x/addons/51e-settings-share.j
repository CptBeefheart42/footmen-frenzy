// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): sends the settings that count in the game to every player's game.
//
// Each player's file is on their own computer, so a choice that changes the game goes to all computers first
// (BlzSendSyncData, "<name>=<value>") and counts for everybody at the same moment. A player can write anything into
// their file, so every game checks each value it gets. This is the only place that sends settings.

globals
    constant string FF_SH_PREFIX = "ffset"
endglobals

// Sends a value of an option for the player at this computer. It counts in this game and is not saved (FF_SH_Set saves).
function FF_SH_Send takes integer option, string value returns nothing
    call BlzSendSyncData(FF_SH_PREFIX, FF_SO_name[option] + "=" + value)
endfunction

// A value has reached every game.
function FF_SH_OnReceive takes nothing returns nothing
    local string data = BlzGetTriggerSyncData()
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer equals = FF_Text_Find(data, "=", 0)
    local string value = SubString(data, equals + 1, StringLength(data))
    local integer option = 0
    if equals > 0 then
        set option = FF_SO_Find(SubString(data, 0, equals))
    endif
    if option > 0 and FF_SO_shared[option] and FF_SO_Valid(option, value) then
        set FF_SO_theirs[slot * FF_SO_MAX + option] = value
        set FF_SU_changed = true
        call FF_SE_Apply(slot, option)
    endif
endfunction

// The map's texts on this computer name the player's own key for clearing the messages.
function FF_SH_NameClearKey takes nothing returns nothing
    set FFKeyClear = FF_KN_Label(FF_KN_Code(FF_SO_mine[FF_SO_KEY_CLEAR]))
endfunction

// Changes one of the player's own options: saved a moment later, and sent when it counts in the game.
function FF_SH_Set takes integer option, string value returns nothing
    if not FF_SO_Valid(option, value) or (value == FF_SO_mine[option] and FF_SS_kept[option] == null) then
        return
    endif
    set FF_SS_kept[option] = null
    set FF_SO_mine[option] = value
    call FF_SH_NameClearKey()
    call FF_SS_Changed()
    if FF_SO_shared[option] then
        call FF_SH_Send(option, value)
    endif
endfunction

// Sets every option this map knows back to its standard value.
function FF_SH_Reset takes nothing returns nothing
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        call FF_SH_Set(option, FF_SO_standard[option])
        set option = option + 1
    endloop
endfunction

// Receives from every slot, and sends the choices that came out of the file.
function FF_SH_Init takes nothing returns nothing
    local trigger receive = CreateTrigger()
    local integer i = 0
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call BlzTriggerRegisterPlayerSyncEvent(receive, Player(i), FF_SH_PREFIX, false)
        set i = i + 1
    endloop
    call TriggerAddAction(receive, function FF_SH_OnReceive)
    call FF_SH_NameClearKey()
    set i = 1
    loop
        exitwhen i > FF_SO_count
        if FF_SO_shared[i] and FF_SO_mine[i] != FF_SO_standard[i] then
            call FF_SH_Send(i, FF_SO_mine[i])
        endif
        set i = i + 1
    endloop
    set receive = null
endfunction
