// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): every key the map listens to: F9, F8, Esc and the players' own.
//
// A key press reaches every player's game. Skills, items, the window and clearing messages happen on the computer of
// the player who pressed; sending gold and selecting summons happen in every game, so their keys are shared options.
// A skill goes off when the map presses the key the game itself has for it (ForceUIKey), so the game does the rest:
// aiming, cooldown, mana. That key is the one of its place on the command card, Z X C V; FF_HK_LoadKeys has the others.
// Items have no such key: 51m-settings-items.j uses them.
//
// Skills and items go off when the key goes down. Everything else, also choosing a new key, waits until it comes up: a
// held key repeats, and a key that has just been chosen must not do its new job at once. Whether Alt belongs to a key is
// settled when it goes down: people let go of Alt first, and then the game reports the key coming up without it. Shift
// changes nothing, so a skill can still be added to the hero's orders with it.
//
// Own keys belong to the page "Hotkeys" (project.json, "menu", "pages"). Without it the map listens to F2, F3, F8, F9 and
// Esc only: F2 clears the messages, F3 sends gold, and nothing selects the summons.

globals
    // the keys that are down, [slot * 256 + the game's number of the key]: the key's number with Alt, 0 when it is up
    integer array FF_HK_down
    trigger array FF_HK_trigger
    boolean FF_HK_ownKeysOn = false
    group FF_HK_units = null
    // the game's key for skill 1-4 of each player's hero, [slot * 4 + 0..3]
    string array FF_HK_skillKey
    // ability code -> 0: its key, 1: its place
    hashtable FF_HK_others = null
    // the game's numbers for the keys held together with another one; they add up
    constant integer FF_HK_SHIFT = 1
    constant integer FF_HK_ALT = 4
    constant integer FF_HK_ALL_HELD = 7
    constant integer FF_HK_BACKSPACE = 8
    constant integer FF_HK_ESCAPE = 27
    constant integer FF_HK_F8 = 119
    constant integer FF_HK_F9 = 120
endglobals

// Whether a unit belongs to "my summons": a summoned unit that can be selected.
function FF_HK_IsSummon takes nothing returns boolean
    local unit u = GetFilterUnit()
    local boolean summon = IsUnitType(u, UNIT_TYPE_SUMMONED) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and FF_UnitAlive(u) and GetUnitAbilityLevel(u, 'Aloc') == 0 and not IsUnitHidden(u)
    set u = null
    return summon
endfunction

// Selects the player's summoned units; without any the selection stays.
function FF_HK_Summons takes player p returns nothing
    local unit u
    call GroupEnumUnitsOfPlayer(FF_HK_units, p, Filter(function FF_HK_IsSummon))
    if FirstOfGroup(FF_HK_units) == null then
        return
    endif
    if GetLocalPlayer() == p then
        call ClearSelection()
    endif
    loop
        set u = FirstOfGroup(FF_HK_units)
        exitwhen u == null
        call GroupRemoveUnit(FF_HK_units, u)
        if GetLocalPlayer() == p then
            call SelectUnit(u, true)
        endif
    endloop
endfunction

// Notes a skill whose key is not the one of its place. `place` is 0-3, or -1 for the place the map's data gives it.
function FF_HK_Other takes integer id, string key, integer place returns nothing
    call SaveStr(FF_HK_others, id, 0, key)
    if place >= 0 then
        call SaveInteger(FF_HK_others, id, 1, place)
    endif
endfunction

// The list of those skills (tools/ff/skill_keys.py compares it with the map's data). The ones with a place of their own
// share theirs with another skill of the hero, or have none in the lowest row.
function FF_HK_LoadKeys takes nothing returns nothing
    set FF_HK_others = InitHashtable()
    call FF_HK_Other('A006', "Z", -1)
    call FF_HK_Other('A00P', "Z", 0)
    call FF_HK_Other('A044', "V", 3)
    call FF_HK_Other('A0B6', "C", 2)
    call FF_HK_Other('A0GG', "X", -1)
    call FF_HK_Other('A0KE', "Z", 0)
    call FF_HK_Other('A0M2', "C", 2)
    call FF_HK_Other('A0OE', "Z", -1)
    call FF_HK_Other('ACs7', "T", -1)
    call FF_HK_Other('ANeg', "E", -1)
    call FF_HK_Other('ANms', "N", -1)
    call FF_HK_Other('ANrg', "B", -1)
    call FF_HK_Other('AOfs', "F", -1)
    call FF_HK_Other('AOmi', "C", -1)
    call FF_HK_Other('AUa2', "D", -1)
endfunction

// The place 0-3 of a skill in the lowest row of the command card, -1 for anything else a hero has.
function FF_HK_PlaceOf takes integer id returns integer
    local integer place = BlzGetAbilityPosX(id)
    if HaveSavedInteger(FF_HK_others, id, 1) then
        return LoadInteger(FF_HK_others, id, 1)
    elseif BlzGetAbilityPosY(id) != 2 or place < 0 or place > 3 then
        return -1
    endif
    return place
endfunction

// Looks up the keys of the skills a hero has now: the four places of the lowest row of the command card.
function FF_HK_ReadSkills takes integer slot, unit hero returns nothing
    local integer n = 0
    local integer id
    local integer place
    local ability a
    loop
        exitwhen n == 4
        set FF_HK_skillKey[slot * 4 + n] = null
        set n = n + 1
    endloop
    set n = 0
    loop
        set a = BlzGetUnitAbilityByIndex(hero, n)
        exitwhen a == null
        set id = BlzGetAbilityId(a)
        set place = FF_HK_PlaceOf(id)
        if place >= 0 then
            if HaveSavedString(FF_HK_others, id, 0) then
                set FF_HK_skillKey[slot * 4 + place] = LoadStr(FF_HK_others, id, 0)
            else
                set FF_HK_skillKey[slot * 4 + place] = SubString("ZXCV", place, place + 1)
            endif
        endif
        set n = n + 1
    endloop
endfunction

// Every second and in every game alike: a hero learns, loses and changes skills.
function FF_HK_OnSecond takes nothing returns nothing
    local integer slot = 1
    local unit hero
    loop
        exitwhen slot > 12
        set hero = FF_SL_Hero(slot)
        if hero != null and GetPlayerController(Player(slot - 1)) == MAP_CONTROL_USER then
            call FF_HK_ReadSkills(slot, hero)
        endif
        set slot = slot + 1
    endloop
    set hero = null
endfunction

// Uses skill 1-4 or item 1-6 (`place` 0-9) of the selected hero of the player at this computer.
function FF_HK_Use takes integer place returns nothing
    local integer slot = GetPlayerId(GetLocalPlayer()) + 1
    if place < 4 then
        if FF_HK_skillKey[slot * 4 + place] == null then
            return
        endif
        set FF_SU_did[FF_SU_SKILL] = true
        call ForceUIKey(FF_HK_skillKey[slot * 4 + place])
    else
        set FF_SU_did[FF_SU_ITEM] = true
        call FF_IT_Use(place - 4)
    endif
endfunction

// The skill 0-3 or item 4-9 the player at this computer uses with a key, -1 for none.
function FF_HK_HeroKey takes integer number returns integer
    local integer place = FF_SO_HERO_KEY_COUNT - 1
    if not FF_KN_Known(number) then
        return -1
    endif
    loop
        exitwhen place < 0 or FF_SO_mine[FF_SO_HERO_KEYS + place] == FF_KN_Name(number)
        set place = place - 1
    endloop
    return place
endfunction

// A key went down on this computer: a skill or an item of the player's selected hero. An item that waits for its target is
// given up by every key but the items' own, which go to every game and decide there (FF_IT_OnKey).
function FF_HK_Press takes integer number returns nothing
    local integer place = FF_HK_HeroKey(number)
    local unit hero = FF_SL_Hero(GetPlayerId(GetLocalPlayer()) + 1)
    if not FF_ES_on and FF_SC_waiting == 0 then
        if place < 4 then
            call FF_IT_Cancel()
        endif
        if place >= 0 and hero != null and IsUnitSelected(hero, GetLocalPlayer()) then
            call FF_HK_Use(place)
        endif
    endif
    set hero = null
endfunction

// A key came up on this computer: the new key of an option, Esc, or clearing the messages.
function FF_HK_Release takes integer number returns nothing
    if FF_ES_on then
        return
    elseif FF_SC_waiting > 0 then
        if number == FF_HK_BACKSPACE then
            call FF_SC_TakeKey(FF_SO_standard[FF_SC_waiting])
        elseif FF_KN_Known(number) then
            call FF_SC_TakeKey(FF_KN_Name(number))
        elseif number == FF_HK_ESCAPE then
            call FF_SC_ShowAll()
        endif
    elseif number == FF_HK_ESCAPE and FF_UI_shown > 0 then
        call FF_UI_Show(0)
    elseif FF_KN_Known(number) and FF_KN_Name(number) == FF_SO_mine[FF_SO_KEY_CLEAR] then
        set FF_SU_did[FF_SU_CLEAR] = true
        call ClearTextMessages()
    endif
endfunction

// A key came up: what every player's game has to do. A player choosing a key only tells the window about it.
function FF_HK_Jobs takes player p, integer number returns nothing
    local integer slot = GetPlayerId(p) + 1
    local string key = FF_KN_Name(number)
    if FF_ES_on then
        return
    elseif number == FF_HK_F9 and FF_CFG_MENU_SETTINGS then
        call FF_TB_Settings(p)
    elseif number == FF_HK_F8 and FF_TB_skinsReady then
        call TriggerExecute(FF_TB_skins)
    elseif slot > 12 or FF_SC_choosing[slot] or not FF_KN_Known(number) then
        return
    elseif key == FF_SO_Of(slot, FF_SO_KEY_POOL) then
        set FF_SU_did[FF_SU_POOL] = FF_SU_did[FF_SU_POOL] or GetLocalPlayer() == p
        call F3_SendAllGold(p)
    elseif key == FF_SO_Of(slot, FF_SO_KEY_SUMMONS) then
        set FF_SU_did[FF_SU_SUMMONS] = FF_SU_did[FF_SU_SUMMONS] or GetLocalPlayer() == p
        call FF_HK_Summons(p)
    endif
endfunction

function FF_HK_OnKey takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local integer number = GetHandleId(BlzGetTriggerPlayerKey())
    local integer place = (GetPlayerId(p) + 1) * 256 + number
    local integer before = FF_HK_down[place]
    if BlzGetTriggerPlayerIsKeyDown() then
        if BlzGetTriggerPlayerMetaKey() == FF_HK_ALT then
            set number = number + FF_KN_ALT
        endif
        set FF_HK_down[place] = number
        if before == 0 and GetLocalPlayer() == p then
            call FF_HK_Press(number)
        endif
    elseif before != 0 then
        set FF_HK_down[place] = 0
        call FF_HK_Jobs(p, before)
        if GetLocalPlayer() == p then
            call FF_HK_Release(before)
        endif
    endif
    set p = null
endfunction

// Listens to a key of a player: going down alone, with Shift, and with Alt when `alt`; coming up with any of Shift,
// Ctrl and Alt held, or the key would count as down for good.
function FF_HK_Key takes trigger t, player p, integer number, boolean alt returns nothing
    local oskeytype key = ConvertOsKeyType(number)
    local integer held = 0
    call BlzTriggerRegisterPlayerKeyEvent(t, p, key, 0, true)
    call BlzTriggerRegisterPlayerKeyEvent(t, p, key, FF_HK_SHIFT, true)
    if alt then
        call BlzTriggerRegisterPlayerKeyEvent(t, p, key, FF_HK_ALT, true)
    endif
    loop
        call BlzTriggerRegisterPlayerKeyEvent(t, p, key, held, false)
        exitwhen held == FF_HK_ALL_HELD
        set held = held + 1
    endloop
    set key = null
endfunction

// Listens to the keys a player can choose, and to those of choosing.
function FF_HK_OwnKeys takes trigger t, player p returns nothing
    local integer i = 0
    loop
        exitwhen i == 26
        call FF_HK_Key(t, p, FF_KN_A + i, true)
        if i < 10 then
            call FF_HK_Key(t, p, FF_KN_NUM0 + i, true)
        endif
        set i = i + 1
    endloop
    call FF_HK_Key(t, p, FF_KN_F2 + 2, false)
    call FF_HK_Key(t, p, FF_HK_BACKSPACE, false)
endfunction

// Listens to the keys of the player a force is being gone through for (ForForce), when a person plays there.
function FF_HK_Listen takes nothing returns nothing
    local player p = GetEnumPlayer()
    local trigger t
    if GetPlayerController(p) != MAP_CONTROL_USER or GetPlayerSlotState(p) != PLAYER_SLOT_STATE_PLAYING then
        set p = null
        return
    endif
    set t = CreateTrigger()
    set FF_HK_trigger[GetPlayerId(p)] = t
    call TriggerAddAction(t, function FF_HK_OnKey)
    call FF_HK_Key(t, p, FF_KN_F2, false)
    call FF_HK_Key(t, p, FF_KN_F2 + 1, false)
    call FF_HK_Key(t, p, FF_HK_F8, false)
    call FF_HK_Key(t, p, FF_HK_F9, false)
    call FF_HK_Key(t, p, FF_HK_ESCAPE, false)
    set t = null
    set p = null
endfunction

function FF_HK_EnableOwnKeysFor takes nothing returns nothing
    local player p = GetEnumPlayer()
    local trigger t = FF_HK_trigger[GetPlayerId(p)]
    if t != null then
        call FF_HK_OwnKeys(t, p)
    endif
    set t = null
    set p = null
endfunction

// Turns on the player's own hotkeys (at map start when enabled, or mid-game in -debug mode).
function FF_HK_EnableOwnKeys takes nothing returns nothing
    if FF_HK_ownKeysOn then
        return
    endif
    set FF_HK_ownKeysOn = true
    call ForForce(GetPlayersAll(), function FF_HK_EnableOwnKeysFor)
    set FF_HK_units = CreateGroup()
    call FF_SL_Init()
    call FF_HK_LoadKeys()
    call FF_IT_Init()
    call TimerStart(CreateTimer(), 1.00, true, function FF_HK_OnSecond)
endfunction

// Listens to the keys of every person in the game. ForForce gives each player's turn a script budget of its own.
function FF_HK_Init takes nothing returns nothing
    call ForForce(GetPlayersAll(), function FF_HK_Listen)
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_HK_EnableOwnKeys()
    endif
endfunction
