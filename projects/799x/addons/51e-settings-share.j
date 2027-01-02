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

// A player chose the gold they keep in the pool menu (anchors.txt): the option follows.
function FF_SH_KeepFromMenu takes nothing returns nothing
    if FF_CFG_MENU_SETTINGS and GetLocalPlayer() == ConvertedPlayer(udg_temp_playernumber) then
        call FF_SH_Set(FF_SO_POOL_KEEP, I2S(udg_pool_threshold[udg_temp_playernumber]))
    endif
endfunction

// Sends the choices that came out of the file.
function FF_SH_SendAll takes nothing returns nothing
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SO_shared[option] and FF_SO_mine[option] != FF_SO_standard[option] then
            call FF_SH_Send(option, FF_SO_mine[option])
        endif
        set option = option + 1
    endloop
endfunction

// Own keys count from now on: takes the ones out of the player's files, which were only kept until now.
function FF_SH_EnableKeys takes nothing returns nothing
    local integer option = 1
    set FF_SO_ownKeys = true
    loop
        exitwhen option > FF_SO_count
        if FF_SS_kept[option] != null and FF_SO_Valid(option, FF_SS_kept[option]) then
            set FF_SO_mine[option] = FF_SS_kept[option]
            set FF_SS_kept[option] = null
            if FF_SO_shared[option] then
                call FF_SH_Send(option, FF_SO_mine[option])
            endif
        endif
        set option = option + 1
    endloop
    call ForForce(bj_FORCE_PLAYER[0], function FF_SS_LoadKeys)
    call FF_SH_NameClearKey()
endfunction

// Receives from every slot. The choices are sent in the moment the game begins.
function FF_SH_Init takes nothing returns nothing
    call FF_OnMessage(FF_SH_PREFIX, function FF_SH_OnReceive)
    call FF_SH_NameClearKey()
    call TimerStart(CreateTimer(), 0.00, false, function FF_SH_SendAll)
endfunction
