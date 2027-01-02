// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the table of all heroes in the Skins window.
//
// The heroes stand in the order of their names. A hero with its own skins has a tick. The table shows FF_HT_ROWS rows; with more heroes than that it scrolls, by its bar
// and by the mouse wheel. What is shown is this player's own and differs from computer to computer.

globals
    constant integer FF_HT_COLUMNS = 14
    constant integer FF_HT_ROWS = 7
    constant integer FF_HT_SIZE = 51
    constant integer FF_HT_STEP = 55
    framehandle FF_HT_page = null
    framehandle array FF_HT_tile
    framehandle array FF_HT_picture
    framehandle array FF_HT_tick
    // what a tile says while the mouse is on it
    framehandle array FF_HT_tip
    // the button for the hero the player has; the scroll bar, null when every hero is in view
    framehandle FF_HT_mine = null
    framehandle FF_HT_bar = null
    // on this player's screen: how many rows are above the shown ones
    integer FF_HT_skip = 0
    // the heroes by name, and the first and the next six letters of a hero's name as numbers that sort like them; a name
    // is in the language of this player's game
    integer array FF_HT_order
    integer array FF_HT_letters
    integer array FF_HT_moreLetters
endglobals

// ---- the order

// Six letters of a name as a number that sorts like them, without the first `skip` ones. Only letters count.
function FF_HT_Number takes hashtable alphabet, string name, integer skip returns integer
    local integer number = 0
    local integer i = 0
    local integer n = 0
    local integer letter
    loop
        exitwhen i >= StringLength(name) or n == skip + 6
        set letter = LoadInteger(alphabet, 0, StringHash(SubString(name, i, i + 1)))
        if letter > 0 then
            set n = n + 1
            if n > skip then
                set number = number * 27 + letter
            endif
        endif
        set i = i + 1
    endloop
    set n = IMaxBJ(n, skip)
    loop
        exitwhen n == skip + 6
        set number = number * 27
        set n = n + 1
    endloop
    return number
endfunction

// Whether a hero's name stands before another one's.
function FF_HT_Before takes integer hero, integer other returns boolean
    if FF_HT_letters[hero] == FF_HT_letters[other] then
        return FF_HT_moreLetters[hero] < FF_HT_moreLetters[other]
    endif
    return FF_HT_letters[hero] < FF_HT_letters[other]
endfunction

function FF_HT_ReadNames takes nothing returns nothing
    local hashtable alphabet = InitHashtable()
    local integer i = 1
    loop
        exitwhen i > 26
        call SaveInteger(alphabet, 0, StringHash(SubString("ABCDEFGHIJKLMNOPQRSTUVWXYZ", i - 1, i)), i)
        set i = i + 1
    endloop
    set i = 1
    loop
        exitwhen i > FF_SK_heroes
        set FF_HT_letters[i] = FF_HT_Number(alphabet, GetObjectName(FF_SK_heroType[i]), 0)
        set FF_HT_moreLetters[i] = FF_HT_Number(alphabet, GetObjectName(FF_SK_heroType[i]), 6)
        set i = i + 1
    endloop
    call FlushParentHashtable(alphabet)
    set alphabet = null
endfunction

function FF_HT_Sort takes nothing returns nothing
    local integer hero = 1
    local integer place
    loop
        exitwhen hero > FF_SK_heroes
        set place = hero
        loop
            exitwhen place == 1 or not FF_HT_Before(hero, FF_HT_order[place - 1])
            set FF_HT_order[place] = FF_HT_order[place - 1]
            set place = place - 1
        endloop
        set FF_HT_order[place] = hero
        set hero = hero + 1
    endloop
endfunction

// ---- the tiles

// How many rows of heroes don't fit.
function FF_HT_Most takes nothing returns integer
    return IMaxBJ((FF_SK_heroes + FF_HT_COLUMNS - 1) / FF_HT_COLUMNS - FF_HT_ROWS, 0)
endfunction

// The hero on a tile (0 first), 0 for none.
function FF_HT_HeroAt takes integer tile returns integer
    local integer place = FF_HT_skip * FF_HT_COLUMNS + tile + 1
    if place > FF_SK_heroes then
        return 0
    endif
    return FF_HT_order[place]
endfunction

// The hero the player at this computer has, 0 for none.
function FF_HT_Mine takes nothing returns integer
    return FF_SK_HeroOf(GetUnitTypeId(udg_herO[GetPlayerId(GetLocalPlayer()) + 1]))
endfunction

// Whether a hero of the player at this computer has its own skins, in words.
function FF_HT_About takes integer hero returns string
    if FF_SK_HasOwn(GetPlayerId(GetLocalPlayer()) + 1, hero) then
        return "has its own skins"
    endif
    return "wears the general skins"
endfunction

function FF_HT_ShowTile takes integer tile returns nothing
    local integer hero = FF_HT_HeroAt(tile)
    call BlzFrameSetVisible(FF_HT_tile[tile], hero > 0)
    if hero > 0 then
        call BlzFrameSetTexture(FF_HT_picture[tile], BlzGetAbilityIcon(FF_SK_heroType[hero]), 0, true)
        call BlzFrameSetVisible(FF_HT_tick[tile], FF_SK_HasOwn(GetPlayerId(GetLocalPlayer()) + 1, hero))
        call BlzFrameSetText(FF_HT_tip[tile], GetObjectName(FF_SK_heroType[hero]) + "  " + FF_UI_GREY + FF_HT_About(hero) + "|r")
    endif
endfunction

// Fills the table.
function FF_HT_Show takes nothing returns nothing
    local integer tile = 0
    loop
        exitwhen tile == FF_HT_COLUMNS * FF_HT_ROWS
        call FF_HT_ShowTile(tile)
        set tile = tile + 1
    endloop
    call BlzFrameSetVisible(FF_HT_mine, FF_HT_Mine() > 0)
endfunction

// The hero a click was on, 0 when it was not on the table.
function FF_HT_Clicked takes framehandle f returns integer
    local integer tile = 0
    if f == FF_HT_mine then
        return FF_HT_Mine()
    endif
    loop
        exitwhen tile == FF_HT_COLUMNS * FF_HT_ROWS
        if f == FF_HT_tile[tile] then
            return FF_HT_HeroAt(tile)
        endif
        set tile = tile + 1
    endloop
    return 0
endfunction

// Shows the table from row `row` (0 first) on.
function FF_HT_Turn takes integer row returns nothing
    set row = IMinBJ(IMaxBJ(row, 0), FF_HT_Most())
    if row != FF_HT_skip then
        set FF_HT_skip = row
        call FF_HT_Show()
    endif
endfunction

// The bar was moved; its top is its highest value. The news of a move comes late, and the wheel may have moved the bar on
// since, so what counts is where the bar is.
function FF_HT_OnBar takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_HT_Turn(FF_HT_Most() - R2I(BlzFrameGetValue(FF_HT_bar) + 0.5))
    endif
endfunction

// The mouse wheel: a row up or down.
function FF_HT_OnWheel takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        if BlzGetTriggerFrameValue() > 0.0 then
            call FF_HT_Turn(FF_HT_skip - 1)
        else
            call FF_HT_Turn(FF_HT_skip + 1)
        endif
        call BlzFrameSetValue(FF_HT_bar, I2R(FF_HT_Most() - FF_HT_skip))
    endif
endfunction

// ---- the parts

function FF_HT_BuildTile takes integer tile, trigger clicks returns nothing
    local integer x = FF_HT_STEP * ModuloInteger(tile, FF_HT_COLUMNS)
    local integer y = 54 + FF_HT_STEP * (tile / FF_HT_COLUMNS)
    local framehandle f = FF_UI_Button("FFPictureButton", FF_HT_page, "", x, y, FF_HT_SIZE, FF_HT_SIZE, clicks)
    set FF_HT_tile[tile] = f
    set FF_HT_picture[tile] = FF_SC_Picture("FFPicture", f, 0, 0, FF_HT_SIZE)
    set FF_HT_tick[tile] = FF_SC_Picture("FFTickBox", f, 27, 27, 24)
    call FF_SC_Picture("FFCheckMark", FF_HT_tick[tile], 0, 0, 24)
    set FF_HT_tip[tile] = FF_UI_Text("FFText", FF_HT_page, "", 0, 2, 524, 44)
    call BlzFrameSetTooltip(f, FF_HT_tip[tile])
    set f = null
endfunction

// The bar at the right, and the wheel over the tiles.
function FF_HT_BuildBar takes nothing returns nothing
    local trigger bar = CreateTrigger()
    local trigger wheel = CreateTrigger()
    local integer tile = 0
    set FF_HT_bar = BlzCreateFrame("FFScrollBar", FF_HT_page, 0, 0)
    call FF_FR_Into(FF_HT_bar, FF_HT_page, 774, 54, 20, FF_HT_STEP * FF_HT_ROWS - 4)
    call BlzFrameSetMinMaxValue(FF_HT_bar, 0.0, I2R(FF_HT_Most()))
    call BlzFrameSetStepSize(FF_HT_bar, 1.0)
    call BlzFrameSetValue(FF_HT_bar, I2R(FF_HT_Most()))
    call BlzTriggerRegisterFrameEvent(bar, FF_HT_bar, FRAMEEVENT_SLIDER_VALUE_CHANGED)
    call TriggerAddAction(bar, function FF_HT_OnBar)
    call BlzTriggerRegisterFrameEvent(wheel, FF_HT_bar, FRAMEEVENT_MOUSE_WHEEL)
    loop
        exitwhen tile == FF_HT_COLUMNS * FF_HT_ROWS
        call BlzTriggerRegisterFrameEvent(wheel, FF_HT_tile[tile], FRAMEEVENT_MOUSE_WHEEL)
        set tile = tile + 1
    endloop
    call TriggerAddAction(wheel, function FF_HT_OnWheel)
    set bar = null
    set wheel = null
endfunction

function FF_HT_Build takes framehandle page, trigger clicks returns nothing
    local integer tile = 0
    set FF_HT_page = BlzCreateFrameByType("FRAME", "FFHeroes", page, "", 0)
    call FF_FR_Into(FF_HT_page, page, 0, 0, FF_UI_PAGE_WIDTH, FF_UI_PAGE_HEIGHT)
    // on their own, so that many heroes don't use up the steps the game allows one piece of code
    call ExecuteFunc("FF_HT_ReadNames")
    call ExecuteFunc("FF_HT_Sort")
    loop
        exitwhen tile == FF_HT_COLUMNS * FF_HT_ROWS
        call FF_HT_BuildTile(tile, clicks)
        set tile = tile + 1
    endloop
    set FF_HT_mine = FF_UI_Button("FFButton", FF_HT_page, "My hero", 534, 2, 260, 42, clicks)
    call FF_UI_Text("FFText", FF_HT_page, FF_UI_GREY + "Click a hero to give it its own skins. A tick marks those that have them.|r", 0, 448, 794, 38)
    if FF_HT_Most() > 0 then
        call FF_HT_BuildBar()
    endif
endfunction
