// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the parts of a page that show and change one option each.
//
// A drop-down, a check box or a key button belongs to one option of the list (51b-settings-options.j). It shows the
// player's own value whenever a page comes up, and hands a new one to FF_SH_Set, which checks, saves and sends it.
//
// Drop-downs and check boxes are made of plain buttons: the game's own ones can't be given a value (it crashes).

globals
    framehandle array FF_SC_control
    // a drop-down's words "a|b|c", one for each value of its option
    string array FF_SC_labels
    // the check mark of a check box
    framehandle array FF_SC_mark
    trigger FF_SC_clicks = null
    // the list a drop-down opens: one for all of them
    constant integer FF_SC_ENTRIES = 5
    framehandle FF_SC_panel = null
    framehandle array FF_SC_entry
    // on this player's screen: the option whose drop-down is open, and the one that waits for a key; 0 for none
    integer FF_SC_listed = 0
    integer FF_SC_waiting = 0
    // for each slot, in every game alike: whether that player is choosing a key
    boolean array FF_SC_choosing
    boolean FF_SC_listening = false
    constant string FF_SC_CHOOSES = "ffkey"
    framehandle FF_SC_keyNote = null
endglobals

// Part `n` (0 first) of a text "a|b|c"; empty past the end.
function FF_SC_Part takes string text, integer n returns string
    local string all = text + "|"
    local integer from = 0
    local integer stop = FF_SO_Where(all, "|", 0)
    loop
        exitwhen stop < 0 or n == 0
        set from = stop + 1
        set stop = FF_SO_Where(all, "|", from)
        set n = n - 1
    endloop
    if stop < 0 then
        return ""
    endif
    return SubString(all, from, stop)
endfunction

// What a key button says: the new key's name, or whose key works without one.
function FF_SC_KeyText takes integer option returns string
    local string label = FF_KN_Label(FF_KN_Code(FF_SO_mine[option]))
    if option == FF_SC_waiting then
        return FF_UI_GOLD + "Press a key|r"
    elseif label == "" then
        return FF_UI_GREY + "Standard|r"
    endif
    return label
endfunction

// Puts the player's value of an option into its control, on their own screen.
function FF_SC_Show takes integer option returns nothing
    local integer place = FF_SE_Choice(option, FF_SO_mine[option])
    if FF_SC_control[option] == null then
        return
    elseif FF_SO_values[option] == FF_SO_ANY_KEY then
        call BlzFrameSetText(FF_SC_control[option], FF_SC_KeyText(option))
    elseif FF_SC_mark[option] != null then
        call BlzFrameSetVisible(FF_SC_mark[option], place == 1)
    else
        call BlzFrameSetText(FF_SC_control[option], FF_SC_Part(FF_SC_labels[option], place))
    endif
endfunction

// Opens the list of a drop-down under its button, on this player's screen; 0 closes it.
function FF_SC_OpenList takes integer option returns nothing
    local integer i = 0
    local string label
    set FF_SC_listed = option
    call BlzFrameSetVisible(FF_SC_panel, option > 0)
    if option == 0 then
        return
    endif
    loop
        exitwhen i == FF_SC_ENTRIES
        set label = FF_SC_Part(FF_SC_labels[option], i)
        call BlzFrameSetVisible(FF_SC_entry[i], label != "")
        call BlzFrameSetText(FF_SC_entry[i], label)
        if label != "" then
            call BlzFrameSetSize(FF_SC_panel, 330 * FF_UI_PX, (i * 34 + 46) * FF_UI_PX)
        endif
        set i = i + 1
    endloop
    call BlzFrameClearAllPoints(FF_SC_panel)
    call BlzFrameSetPoint(FF_SC_panel, FRAMEPOINT_TOPLEFT, FF_SC_control[option], FRAMEPOINT_BOTTOMLEFT, 0.0, 0.0)
endfunction

// Waits for the new key of an option on this player's screen, or for none any more (0). Every game has to know whether
// the player is choosing: the key may send gold or select summons, which every game does.
function FF_SC_Wait takes integer option returns nothing
    if option > 0 and FF_SC_waiting == 0 then
        call BlzSendSyncData(FF_SC_CHOOSES, "1")
    elseif option == 0 and FF_SC_waiting > 0 then
        call BlzSendSyncData(FF_SC_CHOOSES, "0")
    endif
    set FF_SC_waiting = option
endfunction

// A player starts or stops choosing a key. Nothing is selected meanwhile, or the game would use the key as well: for
// the hero's skill, or to stop the troops.
function FF_SC_OnChooses takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local boolean chooses = BlzGetTriggerSyncData() == "1"
    if chooses == FF_SC_choosing[slot] then
        return
    endif
    set FF_SC_choosing[slot] = chooses
    if not chooses then
        call FF_SL_Restore(slot)
        return
    endif
    call FF_SL_Remember(slot)
    if GetLocalPlayer() == GetTriggerPlayer() then
        call ClearSelection()
    endif
endfunction

// The same for every option; lists are closed and no key is waited for any more.
function FF_SC_ShowAll takes nothing returns nothing
    local integer option = 1
    call FF_SC_Wait(0)
    call FF_SC_OpenList(0)
    loop
        exitwhen option > FF_SO_count
        call FF_SC_Show(option)
        set option = option + 1
    endloop
endfunction

// The option a control belongs to, 0 for none.
function FF_SC_OptionOf takes framehandle f returns integer
    local integer option = FF_SO_count
    loop
        exitwhen option == 0 or FF_SC_control[option] == f
        set option = option - 1
    endloop
    return option
endfunction

// A click on a key button: waits for the new key; a second click stops waiting.
function FF_SC_WaitForKey takes integer option returns nothing
    local integer before = FF_SC_waiting
    if before == option then
        call FF_SC_Wait(0)
    else
        call FF_SC_Wait(option)
    endif
    call FF_SC_Show(before)
    call FF_SC_Show(option)
    call BlzFrameSetText(FF_SC_keyNote, "")
endfunction

// A click on a control or on an entry of the open list, on this player's screen.
function FF_SC_Clicked takes framehandle f returns nothing
    local integer option = FF_SC_OptionOf(f)
    local integer listed = FF_SC_listed
    local integer i = 0
    call FF_UI_Release(f)
    call FF_SC_OpenList(0)
    if option == 0 then
        loop
            exitwhen i == FF_SC_ENTRIES
            if f == FF_SC_entry[i] then
                call FF_SH_Set(listed, FF_SC_Part(FF_SO_values[listed], i))
            endif
            set i = i + 1
        endloop
        call FF_SC_Show(listed)
    elseif FF_SO_values[option] == FF_SO_ANY_KEY then
        call FF_SC_WaitForKey(option)
    elseif FF_SC_mark[option] != null then
        call FF_SH_Set(option, FF_SC_Part(FF_SO_values[option], 1 - FF_SE_Choice(option, FF_SO_mine[option])))
        call FF_SC_Show(option)
    elseif listed != option then
        call FF_SC_OpenList(option)
    endif
endfunction

function FF_SC_OnClick takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_SC_Clicked(BlzGetTriggerFrame())
    endif
endfunction

// A picture that lets the mouse through, from a template.
function FF_SC_Picture takes string template, framehandle parent, integer x, integer y, integer size returns framehandle
    local framehandle f = BlzCreateFrame(template, parent, 0, 0)
    call FF_UI_Put(f, parent, x, y, size, size)
    call BlzFrameSetEnable(f, false)
    return f
endfunction

// A drop-down for an option; `labels` are the words for its values "a|b|c", in the same order.
function FF_SC_List takes integer option, string labels, framehandle parent, integer x, integer y returns nothing
    set FF_SC_labels[option] = labels
    set FF_SC_control[option] = FF_UI_Button("FFListButton", parent, "", x, y, 330, 38, FF_SC_clicks)
    call FF_SC_Picture("FFArrow", FF_SC_control[option], 296, 10, 18)
endfunction

// A check box for an option with the values "off|on".
function FF_SC_Check takes integer option, framehandle parent, integer x, integer y returns nothing
    set FF_SC_control[option] = FF_UI_Button("FFCheckBox", parent, "", x, y, 36, 36, FF_SC_clicks)
    set FF_SC_mark[option] = FF_SC_Picture("FFCheckMark", FF_SC_control[option], 0, 0, 36)
endfunction

// A button that shows an option's key and takes a new one.
function FF_SC_Key takes integer option, framehandle parent, integer x, integer y, integer w returns nothing
    set FF_SC_control[option] = FF_UI_Button("FFKeyButton", parent, "", x, y, w, 38, FF_SC_clicks)
endfunction

// The other option of this player that has the key, 0 for none.
function FF_SC_KeyOwner takes integer option, string key returns integer
    local integer other = FF_SO_count
    loop
        exitwhen other == 0
        if other != option and FF_SO_values[other] == FF_SO_ANY_KEY and FF_SO_mine[other] == key then
            return other
        endif
        set other = other - 1
    endloop
    return 0
endfunction

// What the game itself does with a key, empty for nothing.
function FF_SC_GameUse takes integer number returns string
    if number == 'A' then
        return "Attack"
    elseif number == 'H' then
        return "Hold Position"
    elseif number == 'M' then
        return "Move"
    elseif number == 'O' then
        return "the hero's skill menu"
    elseif number == 'P' then
        return "Patrol"
    elseif number == 'S' then
        return "Stop"
    elseif number == 'Z' or number == 'X' or number == 'C' or number == 'V' then
        return "one of the hero's skills"
    endif
    return ""
endfunction

// Gives a key to the option the player has clicked. A key has one job: an option that had it gets none.
function FF_SC_TakeKey takes string key returns nothing
    local integer option = FF_SC_waiting
    local integer number = FF_KN_Code(key)
    local integer other = 0
    local string note = ""
    if key != FF_KN_NONE then
        set other = FF_SC_KeyOwner(option, key)
    endif
    call FF_SC_Wait(0)
    if other > 0 then
        call FF_SH_Set(other, FF_KN_NONE)
        call FF_SC_Show(other)
        set note = FF_KN_Label(number) + " had another job before. It has only the new one."
    elseif FF_SC_GameUse(number) != "" then
        set note = "The game uses " + FF_KN_Label(number) + " for " + FF_SC_GameUse(number) + ", too. Both will happen."
    endif
    call FF_SH_Set(option, key)
    call BlzFrameSetText(FF_SC_keyNote, note)
    call FF_SC_Show(option)
endfunction

// Hears of every player who chooses a key.
function FF_SC_Listen takes nothing returns nothing
    local trigger t
    local integer i = 0
    if FF_SC_listening then
        return
    endif
    set FF_SC_listening = true
    set t = CreateTrigger()
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call BlzTriggerRegisterPlayerSyncEvent(t, Player(i), FF_SC_CHOOSES, false)
        set i = i + 1
    endloop
    call TriggerAddAction(t, function FF_SC_OnChooses)
    set t = null
endfunction

// Makes the list all drop-downs share, above every window.
function FF_SC_Init takes nothing returns nothing
    local integer i = 0
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_SC_Listen()
    endif
    set FF_SC_clicks = CreateTrigger()
    call TriggerAddAction(FF_SC_clicks, function FF_SC_OnClick)
    call TriggerAddAction(FF_UI_turned, function FF_SC_ShowAll)
    set FF_SC_panel = BlzCreateFrame("FFListPanel", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), 0, 0)
    call BlzFrameSetLevel(FF_SC_panel, 60)
    loop
        exitwhen i == FF_SC_ENTRIES
        set FF_SC_entry[i] = FF_UI_Button("FFListEntry", FF_SC_panel, "", 6, 6 + 34 * i, 318, 34, FF_SC_clicks)
        set i = i + 1
    endloop
    call BlzFrameSetVisible(FF_SC_panel, false)
endfunction
