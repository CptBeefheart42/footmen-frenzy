// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): using one of the hero's six items by a key of the player's own.
//
// The game has no key a map could press for an item (ForceUIKey does nothing there), so the key's press goes to every
// player's game (BlzSendSyncData) and the map lets the hero use the item. An item that needs a target waits for a left
// click for six seconds; a right click or the same key again gives up, except that the key's second press takes a town
// portal home.
//
// The clicked unit is sent as its place in a list every game makes alike for that click. Its handle number would not
// do: it may differ from computer to computer, and then the games would go apart.

globals
    constant string FF_IT_KEY = "ffitem"
    constant string FF_IT_TARGET = "ffaim"
    constant integer FF_IT_MOST = 150
    constant real FF_IT_AROUND = 700.0
    // how far from the click a unit may be that the mouse has missed, and how many of them are tried
    constant real FF_IT_NEAR = 200.0
    constant integer FF_IT_TRIES = 5
    // item types that need a target: saved as true under their code
    hashtable FF_IT_aimed = null
    // for each slot: the item that waits for a target, the hero holding it, its mouse events (made on first need), and the click
    item array FF_IT_item
    unit array FF_IT_caster
    trigger array FF_IT_mouse
    boolean array FF_IT_clicked
    // whether the player's selection has to come back
    boolean array FF_IT_aiming
    real array FF_IT_x
    real array FF_IT_y
    // the units around the click, [slot * FF_IT_MOST + 0..]
    unit array FF_IT_unit
    integer array FF_IT_units
    // runs while the item waits; a click long after the key must not use it
    timer array FF_IT_time
    constant real FF_IT_PATIENCE = 6.0
    group FF_IT_group = null
endglobals

// Notes an item type that needs a target.
function FF_IT_Aim takes integer id returns nothing
    call SaveBoolean(FF_IT_aimed, id, 0, true)
endfunction

// The list of them (tools/ff/item_targets.py compares it with the map's data).
function FF_IT_LoadAimed takes nothing returns nothing
    set FF_IT_aimed = InitHashtable()
    call FF_IT_Aim('I000')
    call FF_IT_Aim('I004')
    call FF_IT_Aim('I005')
    call FF_IT_Aim('I009')
    call FF_IT_Aim('I00H')
    call FF_IT_Aim('I00J')
    call FF_IT_Aim('I011')
    call FF_IT_Aim('I017')
    call FF_IT_Aim('I01H')
    call FF_IT_Aim('I01O')
    call FF_IT_Aim('I01P')
    call FF_IT_Aim('I01Q')
    call FF_IT_Aim('I01Y')
    call FF_IT_Aim('I020')
    call FF_IT_Aim('I021')
    call FF_IT_Aim('I022')
    call FF_IT_Aim('I023')
    call FF_IT_Aim('I024')
    call FF_IT_Aim('I02F')
    call FF_IT_Aim('I02T')
    call FF_IT_Aim('I030')
    call FF_IT_Aim('desc')
    call FF_IT_Aim('gobm')
    call FF_IT_Aim('hslv')
    call FF_IT_Aim('infs')
    call FF_IT_Aim('nams')
    call FF_IT_Aim('pams')
    call FF_IT_Aim('spre')
    call FF_IT_Aim('ssil')
    call FF_IT_Aim('stel')
    call FF_IT_Aim('stwp')
    call FF_IT_Aim('tcas')
    call FF_IT_Aim('tgrh')
    call FF_IT_Aim('whwd')
    call FF_IT_Aim('will')
    call FF_IT_Aim('wneg')
    call FF_IT_Aim('woms')
    call FF_IT_Aim('wswd')
endfunction

// Whether an item needs a target.
function FF_IT_NeedsTarget takes item it returns boolean
    return HaveSavedBoolean(FF_IT_aimed, GetItemTypeId(it), 0)
endfunction

// Gives up the item that waits for a target.
function FF_IT_Stop takes integer slot returns nothing
    set FF_IT_item[slot] = null
    set FF_IT_caster[slot] = null
    set FF_IT_clicked[slot] = false
    if FF_IT_mouse[slot] != null then
        call DisableTrigger(FF_IT_mouse[slot])
    endif
endfunction

// Lists the units around the click, in the same order in every game.
function FF_IT_Look takes integer slot returns nothing
    local unit u
    local integer n = 0
    call GroupEnumUnitsInRange(FF_IT_group, FF_IT_x[slot], FF_IT_y[slot], FF_IT_AROUND, null)
    loop
        set u = FirstOfGroup(FF_IT_group)
        exitwhen u == null or n == FF_IT_MOST
        call GroupRemoveUnit(FF_IT_group, u)
        set FF_IT_unit[slot * FF_IT_MOST + n] = u
        set n = n + 1
    endloop
    call GroupClear(FF_IT_group)
    set FF_IT_units[slot] = n
    set u = null
endfunction

// On the computer of the player who clicked: sends the place in the list of the unit under the mouse, -1 for none.
function FF_IT_SendTarget takes integer slot returns nothing
    local unit under = BlzGetMouseFocusUnit()
    local integer n = FF_IT_units[slot] - 1
    if under == null then
        set n = -1
    endif
    loop
        exitwhen n < 0 or FF_IT_unit[slot * FF_IT_MOST + n] == under
        set n = n - 1
    endloop
    call BlzSendSyncData(FF_IT_TARGET, I2S(n))
    set under = null
endfunction

// A player whose item waits pressed a mouse button. A click on the game's panels has no place on the map.
function FF_IT_OnMouse takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local mousebuttontype button = BlzGetTriggerPlayerMouseButton()
    local real x = BlzGetTriggerPlayerMouseX()
    local real y = BlzGetTriggerPlayerMouseY()
    if FF_IT_clicked[slot] then
        set button = null
        return
    elseif button == MOUSE_BUTTON_TYPE_RIGHT then
        call FF_IT_Stop(slot)
    elseif button == MOUSE_BUTTON_TYPE_LEFT and (x != 0.0 or y != 0.0) then
        call PauseTimer(FF_IT_time[slot])
        set FF_IT_clicked[slot] = true
        set FF_IT_x[slot] = x
        set FF_IT_y[slot] = y
        call FF_IT_Look(slot)
        if GetLocalPlayer() == GetTriggerPlayer() then
            call FF_IT_SendTarget(slot)
        endif
    endif
    set button = null
endfunction

// Nobody clicked in time.
function FF_IT_OnLate takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        if FF_IT_time[slot] == GetExpiredTimer() then
            call FF_IT_Stop(slot)
        endif
        set slot = slot + 1
    endloop
endfunction

// The item of a player waits for the next click.
function FF_IT_Wait takes integer slot, unit hero, item it returns nothing
    local string text = "Click the target. Right-click to cancel."
    if FF_IT_mouse[slot] == null then
        set FF_IT_time[slot] = CreateTimer()
        set FF_IT_mouse[slot] = CreateTrigger()
        call TriggerRegisterPlayerEvent(FF_IT_mouse[slot], Player(slot - 1), EVENT_PLAYER_MOUSE_DOWN)
        call TriggerAddAction(FF_IT_mouse[slot], function FF_IT_OnMouse)
    endif
    call EnableTrigger(FF_IT_mouse[slot])
    call TimerStart(FF_IT_time[slot], FF_IT_PATIENCE, false, function FF_IT_OnLate)
    set FF_IT_item[slot] = it
    set FF_IT_caster[slot] = hero
    call FF_SL_Remember(slot)
    if GetItemTypeId(it) == 'stwp' then
        set text = "Click where to go, or press the key again to go home."
    endif
    call DisplayTimedTextToPlayer(Player(slot - 1), 0.0, 0.0, FF_IT_PATIENCE, text)
endfunction

// A key for item 1-6 reached every game.
function FF_IT_OnKey takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer place = S2I(BlzGetTriggerSyncData())
    local unit hero = FF_SL_Hero(slot)
    local item before = FF_IT_item[slot]
    local item it = null
    call FF_IT_Stop(slot)
    if hero != null and GetOwningPlayer(hero) == GetTriggerPlayer() and place >= 0 and place < 6 then
        set it = UnitItemInSlot(hero, place)
    endif
    if it == null then
        set before = null
    elseif it != before and FF_IT_NeedsTarget(it) then
        call FF_IT_Wait(slot, hero, it)
    elseif it != before then
        call UnitUseItem(hero, it)
    elseif GetItemTypeId(it) == 'stwp' and udg_base[slot] != null then
        call UnitUseItemTarget(hero, it, udg_base[slot])
    endif
    set hero = null
    set before = null
    set it = null
endfunction

// The click that aimed an item also selected what was under the mouse: the player's own selection comes back.
function FF_IT_Reselect takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        if FF_IT_aiming[slot] then
            set FF_IT_aiming[slot] = false
            call FF_SL_Restore(slot)
        endif
        set slot = slot + 1
    endloop
    call DestroyTimer(GetExpiredTimer())
endfunction

// Uses the item on the unit of the list that is nearest to the click and that the item takes: a unit on the move is
// no longer under the mouse when the click arrives.
function FF_IT_UseNear takes integer slot, unit hero, item it returns nothing
    local integer tries = 0
    local integer i
    local integer best
    local real d
    local real nearest
    loop
        exitwhen tries == FF_IT_TRIES
        set best = -1
        set nearest = FF_IT_NEAR
        set i = slot * FF_IT_MOST
        loop
            exitwhen i == slot * FF_IT_MOST + FF_IT_units[slot]
            set d = SquareRoot(Pow(GetUnitX(FF_IT_unit[i]) - FF_IT_x[slot], 2.0) + Pow(GetUnitY(FF_IT_unit[i]) - FF_IT_y[slot], 2.0))
            if FF_IT_unit[i] != null and d < nearest and IsUnitVisible(FF_IT_unit[i], GetOwningPlayer(hero)) then
                set best = i
                set nearest = d
            endif
            set i = i + 1
        endloop
        exitwhen best < 0
        exitwhen UnitUseItemTarget(hero, it, FF_IT_unit[best])
        set FF_IT_unit[best] = null
        set tries = tries + 1
    endloop
endfunction

// The target of a click reached every game.
function FF_IT_OnTarget takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer n = S2I(BlzGetTriggerSyncData())
    local unit hero = FF_IT_caster[slot]
    local item it = FF_IT_item[slot]
    local boolean used = false
    if hero == null then
        set hero = FF_SL_Hero(slot)
    endif
    if FF_IT_clicked[slot] and it != null and hero != null and UnitHasItem(hero, it) then
        if n >= 0 and n < FF_IT_units[slot] then
            set used = UnitUseItemTarget(hero, it, FF_IT_unit[slot * FF_IT_MOST + n])
        endif
        if not used and not UnitUseItemPoint(hero, it, FF_IT_x[slot], FF_IT_y[slot]) then
            call FF_IT_UseNear(slot, hero, it)
        endif
    endif
    if FF_IT_clicked[slot] then
        call FF_IT_Stop(slot)
        set FF_IT_aiming[slot] = true
        call TimerStart(CreateTimer(), 0.25, false, function FF_IT_Reselect)
    endif
    set hero = null
    set it = null
endfunction

// Uses item 1-6 (`place` 0-5) of the hero of the player at this computer.
function FF_IT_Use takes integer place returns nothing
    call BlzSendSyncData(FF_IT_KEY, I2S(place))
endfunction

// Receives the item keys and targets of every person in the game.
function FF_IT_Init takes nothing returns nothing
    local trigger key = CreateTrigger()
    local trigger target = CreateTrigger()
    local integer i = 0
    set FF_IT_group = CreateGroup()
    call FF_IT_LoadAimed()
    loop
        exitwhen i == 12
        if GetPlayerController(Player(i)) == MAP_CONTROL_USER then
            call BlzTriggerRegisterPlayerSyncEvent(key, Player(i), FF_IT_KEY, false)
            call BlzTriggerRegisterPlayerSyncEvent(target, Player(i), FF_IT_TARGET, false)
        endif
        set i = i + 1
    endloop
    call TriggerAddAction(key, function FF_IT_OnKey)
    call TriggerAddAction(target, function FF_IT_OnTarget)
    set key = null
    set target = null
endfunction
