// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): puts a player's selection away and brings it back.
//
// Choosing a key and aiming an item both change what is selected for a moment. Every game lists the player's units in
// the same order; which of them are selected is known for certain on the player's own computer alone, so only that
// computer uses it.

globals
    constant integer FF_SL_MOST = 150
    group FF_SL_group = null
    // the units of each slot, [slot * FF_SL_MOST + 0..], and whether this computer's player had them selected
    unit array FF_SL_unit
    boolean array FF_SL_had
    integer array FF_SL_units
    // the owned hero each player selected last (1-12), null when none; synced by WC3's selection events
    unit array FF_SL_selectedHero
endglobals

// The hero hotkeys act on for slot `slot` (1-12): their selected owned hero, or their primary hero.
function FF_SL_Hero takes integer slot returns unit
    local unit u = FF_SL_selectedHero[slot]
    if u != null and GetOwningPlayer(u) == Player(slot - 1) then
        return u
    endif
    return udg_herO[slot]
endfunction

function FF_SL_OnSelect takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local unit u = GetTriggerUnit()
    local integer slot = GetPlayerId(p) + 1
    if slot >= 1 and slot <= 12 then
        if GetTriggerEventId() == EVENT_PLAYER_UNIT_SELECTED then
            if GetOwningPlayer(u) == p and IsUnitType(u, UNIT_TYPE_HERO) then
                set FF_SL_selectedHero[slot] = u
            endif
        elseif FF_SL_selectedHero[slot] == u then
            set FF_SL_selectedHero[slot] = null
        endif
    endif
    set u = null
    set p = null
endfunction

// Tracks which owned hero each person has selected (for multi-hero hotkey support).
function FF_SL_Init takes nothing returns nothing
    local trigger t = CreateTrigger()
    local integer i = 0
    loop
        exitwhen i == 12
        if GetPlayerController(Player(i)) == MAP_CONTROL_USER and GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING then
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_UNIT_SELECTED, null)
            call TriggerRegisterPlayerUnitEvent(t, Player(i), EVENT_PLAYER_UNIT_DESELECTED, null)
        endif
        set i = i + 1
    endloop
    call TriggerAddAction(t, function FF_SL_OnSelect)
    set t = null
endfunction

// Notes what the player has selected of their own units.
function FF_SL_Remember takes integer slot returns nothing
    local player p = Player(slot - 1)
    local unit u
    local integer n = 0
    if FF_SL_group == null then
        set FF_SL_group = CreateGroup()
    endif
    call GroupEnumUnitsOfPlayer(FF_SL_group, p, null)
    loop
        set u = FirstOfGroup(FF_SL_group)
        exitwhen u == null or n == FF_SL_MOST
        call GroupRemoveUnit(FF_SL_group, u)
        set FF_SL_unit[slot * FF_SL_MOST + n] = u
        set FF_SL_had[slot * FF_SL_MOST + n] = IsUnitSelected(u, p)
        set n = n + 1
    endloop
    call GroupClear(FF_SL_group)
    set FF_SL_units[slot] = n
    set u = null
    set p = null
endfunction

// Selects what FF_SL_Remember noted, as far as it is still alive; once, and nothing when nothing was selected.
function FF_SL_Restore takes integer slot returns nothing
    local boolean here = GetLocalPlayer() == Player(slot - 1)
    local boolean cleared = false
    local integer i = slot * FF_SL_MOST
    local integer stop = i + FF_SL_units[slot]
    loop
        exitwhen i == stop
        if here and FF_SL_had[i] and FF_UnitAlive(FF_SL_unit[i]) then
            if not cleared then
                call ClearSelection()
                set cleared = true
            endif
            call SelectUnit(FF_SL_unit[i], true)
        endif
        set FF_SL_unit[i] = null
        set i = i + 1
    endloop
    set FF_SL_units[slot] = 0
endfunction
