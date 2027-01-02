// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): counts which settings are used -> CustomMapData/ff_menu_<token>.txt
// (FF_DataFile: the token tells concurrent games on one bot box apart). docs/settings-format.md describes the file.
//
//   format,1
//   people,<players>,<observers>        who could have used the menu
//   option,<name>,<value>,<n>           n people have this value, which is not the standard one
//   did,<name>,<n>                      n people did this at least once: page.<label>, key.<option>, use.<what>, zoom
//
// The file is anonymous: it holds only how many, never a name, a slot or the key somebody chose. Only the bots' clients
// write it. project.json switches the counting off ("menu", "usage").
//
// What a player did is noted on their own computer (FF_SU_did); every 10 seconds it reports what is new, each thing once
// per game. The choices in the menu that count in the game have reached every computer anyway (FF_SO_Of).

globals
    constant string FF_SU_PREFIX = "ffuse"
    constant integer FF_SU_MAX = 128
    constant integer FF_SU_SKILL = 1
    constant integer FF_SU_ITEM = 2
    constant integer FF_SU_POOL = 3
    constant integer FF_SU_SUMMONS = 4
    constant integer FF_SU_CLEAR = 5
    constant integer FF_SU_RESET = 6
    constant integer FF_SU_ZOOM = 7
    integer FF_SU_count = 0
    string array FF_SU_name
    // the thing that stands for an own key of an option, and for a page; 0 for none
    integer array FF_SU_ofOption
    integer array FF_SU_ofPage
    // on this player's computer
    boolean array FF_SU_did
    boolean array FF_SU_sent
    // the same on every computer
    // who counts: every person who was there at the start, also after leaving
    boolean array FF_SU_person
    boolean array FF_SU_counted
    integer array FF_SU_total
    integer FF_SU_players = 0
    integer FF_SU_observers = 0
    // something changed since the last write
    boolean FF_SU_changed = true
endglobals

function FF_SU_Add takes string name returns integer
    set FF_SU_count = FF_SU_count + 1
    set FF_SU_name[FF_SU_count] = name
    return FF_SU_count
endfunction

// Whether slot `slot` (1-24) is a person, not a bot and not a computer.
function FF_SU_IsPerson takes integer slot returns boolean
    local player p = Player(slot - 1)
    local boolean person = GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and not FF_IsBotName(GetPlayerName(p))
    set p = null
    return person
endfunction

// Notes what this computer's player has: own keys and an own zoom.
function FF_SU_Look takes nothing returns nothing
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SU_ofOption[option] > 0 and FF_SO_mine[option] != FF_SO_standard[option] then
            set FF_SU_did[FF_SU_ofOption[option]] = true
        endif
        set option = option + 1
    endloop
    if zoom_Get() != FF_SM_ZOOM then
        set FF_SU_did[FF_SU_ZOOM] = true
    endif
endfunction

// Reports what is new on this computer.
function FF_SU_Report takes nothing returns nothing
    local integer thing = 1
    loop
        exitwhen thing > FF_SU_count
        if FF_SU_did[thing] and not FF_SU_sent[thing] then
            set FF_SU_sent[thing] = true
            call BlzSendSyncData(FF_SU_PREFIX, I2S(thing))
        endif
        set thing = thing + 1
    endloop
endfunction

// A report has reached every computer: each person counts once for each thing.
function FF_SU_OnReceive takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer thing = S2I(BlzGetTriggerSyncData())
    if thing < 1 or thing > FF_SU_count or FF_SU_counted[slot * FF_SU_MAX + thing] or not FF_SU_person[slot] then
        return
    endif
    set FF_SU_counted[slot * FF_SU_MAX + thing] = true
    set FF_SU_total[thing] = FF_SU_total[thing] + 1
    set FF_SU_changed = true
endfunction

// How many people from slot `first` on have this value of an option; 0 when an earlier slot has it too.
function FF_SU_Having takes integer option, string value, integer first returns integer
    local integer slot = 1
    local integer n = 0
    loop
        exitwhen slot > bj_MAX_PLAYER_SLOTS
        if FF_SU_person[slot] and FF_SO_Of(slot, option) == value then
            if slot < first then
                return 0
            endif
            set n = n + 1
        endif
        set slot = slot + 1
    endloop
    return n
endfunction

// The rows of an option: one for each value somebody has, except the standard value.
function FF_SU_WriteOption takes integer option returns nothing
    local integer slot = 1
    local integer n
    local string value
    loop
        exitwhen slot > bj_MAX_PLAYER_SLOTS
        set value = FF_SO_Of(slot, option)
        if FF_SU_person[slot] and value != FF_SO_standard[option] then
            set n = FF_SU_Having(option, value, slot)
            if n > 0 then
                call Preload("option," + FF_SO_name[option] + "," + value + "," + I2S(n))
            endif
        endif
        set slot = slot + 1
    endloop
endfunction

// Writes the file.
function FF_SU_Write takes nothing returns nothing
    local integer i = 1
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload("format,1")
    call Preload("people," + I2S(FF_SU_players) + "," + I2S(FF_SU_observers))
    loop
        exitwhen i > FF_SO_count
        if FF_SO_shared[i] and FF_SO_values[i] != FF_SO_ANY_KEY then
            call FF_SU_WriteOption(i)
        endif
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > FF_SU_count
        if FF_SU_total[i] > 0 then
            call Preload("did," + FF_SU_name[i] + "," + I2S(FF_SU_total[i]))
        endif
        set i = i + 1
    endloop
    call PreloadGenEnd(FF_DataFile("ff_menu"))
endfunction

function FF_SU_Tick takes nothing returns nothing
    if FF_ES_on then
        return
    endif
    call FF_SU_Look()
    call FF_SU_Report()
    if FF_SU_changed and FF_LocalClientIsBot() then
        call FF_SU_Write()
    endif
    set FF_SU_changed = false
endfunction

// A page has come up on this player's screen.
function FF_SU_OnTurn takes nothing returns nothing
    if FF_UI_shown > 0 then
        set FF_SU_did[FF_SU_ofPage[FF_UI_page[FF_UI_shown]]] = true
    endif
endfunction

// The things to count: the fixed ones, one for each option that is a key, one for each page.
function FF_SU_List takes nothing returns nothing
    local integer i = 1
    call FF_SU_Add("use.skill")
    call FF_SU_Add("use.item")
    call FF_SU_Add("use.pool")
    call FF_SU_Add("use.summons")
    call FF_SU_Add("use.clear")
    call FF_SU_Add("use.reset")
    call FF_SU_Add("zoom")
    loop
        exitwhen i > FF_SO_count
        if FF_SO_values[i] == FF_SO_ANY_KEY then
            set FF_SU_ofOption[i] = FF_SU_Add("key." + FF_SO_name[i])
        endif
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > FF_UI_pages
        set FF_SU_ofPage[i] = FF_SU_Add("page." + StringCase(FF_UI_pageLabel[i], false))
        set i = i + 1
    endloop
endfunction

// Starts counting; the windows and their pages must be there.
function FF_SU_Init takes nothing returns nothing
    local trigger receive = CreateTrigger()
    local integer slot = 1
    call FF_SU_List()
    loop
        exitwhen slot > bj_MAX_PLAYER_SLOTS
        set FF_SU_person[slot] = FF_SU_IsPerson(slot)
        if FF_SU_person[slot] then
            if slot > 12 then
                set FF_SU_observers = FF_SU_observers + 1
            else
                set FF_SU_players = FF_SU_players + 1
            endif
        endif
        call BlzTriggerRegisterPlayerSyncEvent(receive, Player(slot - 1), FF_SU_PREFIX, false)
        set slot = slot + 1
    endloop
    call TriggerAddAction(receive, function FF_SU_OnReceive)
    call TriggerAddAction(FF_UI_turned, function FF_SU_OnTurn)
    call TimerStart(CreateTimer(), 10.00, true, function FF_SU_Tick)
    set receive = null
endfunction
