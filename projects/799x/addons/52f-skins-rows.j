// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the rows of skins in the Skins window.
//
// Every kind of skin has one row, for one hero or for all heroes: a click on a skin puts it on. One the player may not
// wear is dim; a click on it says whom it is for and offers to try it on. A row with more skins than places turns with its
// arrows. Nothing here knows a skin or a kind by name.
//
// What is open and picked is this player's own and differs from computer to computer.

globals
    constant integer FF_SR_TILES = 5
    // the rows start below the head of a page, whose buttons they would cover
    constant integer FF_SR_TOP = 50
    constant string FF_SR_GREEN = "|cff86e99d"
    constant string FF_SR_ORANGE = "|cffffb27a"
    constant string FF_SR_HINT = "Click a skin to put it on. Dim ones are locked."
    constant string FF_SR_HINT_ONE = "Click a skin to change only this hero. Dim ones are locked."
    framehandle FF_SR_box = null
    // by row: its arrows, and the edge around the skin in use
    framehandle array FF_SR_back
    framehandle array FF_SR_next
    framehandle array FF_SR_used
    // by FF_SR_Place(row, tile)
    framehandle array FF_SR_tile
    framehandle array FF_SR_picture
    framehandle array FF_SR_name
    // the line below: the locked skin the player has clicked
    framehandle FF_SR_edge = null
    framehandle FF_SR_note = null
    framehandle FF_SR_try = null
    // on this player's screen: whose rows these are (0: all heroes), the skin in each place (0: none), how many skins of
    // a row are skipped and how many it has, and the locked skin picked
    integer FF_SR_hero = 0
    integer array FF_SR_shown
    integer array FF_SR_skip
    integer array FF_SR_count
    integer FF_SR_picked = 0
endglobals

// The slot of the player at this computer.
function FF_SR_Me takes nothing returns integer
    return GetPlayerId(GetLocalPlayer()) + 1
endfunction

// Rows are numbered like the kinds, from 1; tiles from 0.
function FF_SR_Place takes integer row, integer tile returns integer
    return row * FF_SR_TILES + tile
endfunction

// Puts an edge around a tile.
function FF_SR_Surround takes framehandle edge, framehandle tile returns nothing
    call BlzFrameClearAllPoints(edge)
    call BlzFrameSetPoint(edge, FRAMEPOINT_TOPLEFT, tile, FRAMEPOINT_TOPLEFT, -2 * FF_UI_PX, 2 * FF_UI_PX)
    call BlzFrameSetVisible(edge, true)
endfunction

// Chooses the skins for the tiles of a row and counts all of them.
function FF_SR_Choose takes integer row returns nothing
    local integer skin = 1
    local integer n = 0
    local integer tile = 0
    loop
        exitwhen tile == FF_SR_TILES
        set FF_SR_shown[FF_SR_Place(row, tile)] = 0
        set tile = tile + 1
    endloop
    loop
        exitwhen skin > FF_SK_count
        if FF_SK_kind[skin] == row and FF_SK_Listed(FF_SR_Me(), skin) then
            if n >= FF_SR_skip[row] and n < FF_SR_skip[row] + FF_SR_TILES then
                set FF_SR_shown[FF_SR_Place(row, n - FF_SR_skip[row])] = skin
            endif
            set n = n + 1
        endif
        set skin = skin + 1
    endloop
    set FF_SR_count[row] = n
endfunction

// Shows a skin in its place: green when it is in use, orange and dim when the player may not wear it.
function FF_SR_ShowTile takes integer row, integer tile returns nothing
    local integer place = FF_SR_Place(row, tile)
    local integer skin = FF_SR_shown[place]
    local string name = FF_SK_name[skin]
    call BlzFrameSetVisible(FF_SR_tile[place], skin > 0)
    if skin == 0 then
        return
    endif
    call BlzFrameSetTexture(FF_SR_picture[place], FF_SK_picture[skin], 0, true)
    call BlzFrameSetAlpha(FF_SR_picture[place], 255)
    if FF_SK_Worn(FF_SR_Me(), FF_SR_hero, row) == FF_SK_number[skin] then
        set name = FF_SR_GREEN + name + "|r"
        call FF_SR_Surround(FF_SR_used[row], FF_SR_tile[place])
    elseif not FF_SK_MayWear(FF_SR_Me(), skin) then
        set name = FF_SR_ORANGE + name + "|r"
        call BlzFrameSetAlpha(FF_SR_picture[place], 110)
    endif
    call BlzFrameSetText(FF_SR_name[place], name)
    if skin == FF_SR_picked then
        call FF_SR_Surround(FF_SR_edge, FF_SR_tile[place])
    endif
endfunction

// The line below the rows. Trying on needs a hero to put the skin on.
function FF_SR_ShowPicked takes nothing returns nothing
    local boolean trying = FF_SK_trying[FF_SR_Me()] > 0
    local string note = FF_UI_GREY + FF_SR_HINT + "|r"
    if FF_SR_hero > 0 then
        set note = FF_UI_GREY + FF_SR_HINT_ONE + "|r"
    endif
    if FF_SR_picked > 0 then
        set note = FF_SK_name[FF_SR_picked] + "  " + FF_SR_ORANGE + "For: " + FF_SK_groupName[FF_SK_group[FF_SR_picked]] + "|r"
    endif
    if trying then
        set note = FF_SK_name[FF_SK_trying[FF_SR_Me()]] + "  " + FF_UI_GREY + "Only you see it, for " + I2S(FF_SK_TRY_TIME) + " seconds.|r"
        call BlzFrameSetText(FF_SR_try, "Take it off")
    else
        call BlzFrameSetText(FF_SR_try, "Try it on")
    endif
    call BlzFrameSetText(FF_SR_note, note)
    call BlzFrameSetVisible(FF_SR_try, trying or (FF_SR_picked > 0 and udg_herO[FF_SR_Me()] != null))
endfunction

// Fills the rows for a hero, or for all heroes (0).
function FF_SR_Show takes integer hero returns nothing
    local integer row = 1
    local integer tile
    set FF_SR_hero = hero
    if FF_SK_MayWear(FF_SR_Me(), FF_SR_picked) then
        set FF_SR_picked = 0
    endif
    call BlzFrameSetVisible(FF_SR_edge, false)
    loop
        exitwhen row > FF_SK_kinds
        call FF_SR_Choose(row)
        call BlzFrameSetVisible(FF_SR_used[row], false)
        set tile = 0
        loop
            exitwhen tile == FF_SR_TILES
            call FF_SR_ShowTile(row, tile)
            set tile = tile + 1
        endloop
        call BlzFrameSetVisible(FF_SR_back[row], FF_SR_skip[row] > 0)
        call BlzFrameSetVisible(FF_SR_next[row], FF_SR_skip[row] + FF_SR_TILES < FF_SR_count[row])
        set row = row + 1
    endloop
    call FF_SR_ShowPicked()
endfunction

// Ends trying on, when the player tries something on.
function FF_SR_StopTrying takes nothing returns nothing
    if FF_SK_trying[FF_SR_Me()] > 0 then
        call FF_SK_AskTry(0)
    endif
endfunction

// A click on a skin: puts it on, or picks it when it is locked.
function FF_SR_Take takes integer skin returns nothing
    set FF_SR_picked = 0
    if not FF_SK_MayWear(FF_SR_Me(), skin) then
        set FF_SR_picked = skin
        return
    endif
    call FF_SR_StopTrying()
    if FF_SK_Chosen(FF_SR_Me(), FF_SR_hero, FF_SK_kind[skin]) != FF_SK_number[skin] then
        call FF_SF_Choose(FF_SR_hero, skin)
    endif
endfunction

// A click on this player's screen; does nothing when it was not on the rows.
function FF_SR_Clicked takes framehandle f returns nothing
    local integer row = 1
    local integer tile
    if f == FF_SR_try then
        if FF_SK_trying[FF_SR_Me()] > 0 then
            call FF_SR_StopTrying()
        else
            call FF_SK_AskTry(FF_SR_picked)
        endif
        return
    endif
    loop
        exitwhen row > FF_SK_kinds
        if f == FF_SR_back[row] then
            set FF_SR_skip[row] = IMaxBJ(FF_SR_skip[row] - FF_SR_TILES, 0)
        elseif f == FF_SR_next[row] then
            set FF_SR_skip[row] = FF_SR_skip[row] + FF_SR_TILES
        endif
        set tile = 0
        loop
            exitwhen tile == FF_SR_TILES
            if f == FF_SR_tile[FF_SR_Place(row, tile)] then
                call FF_SR_Take(FF_SR_shown[FF_SR_Place(row, tile)])
            endif
            set tile = tile + 1
        endloop
        set row = row + 1
    endloop
endfunction

// ---- the parts

// A coloured picture with a black one on it, which leaves a thin line on every side of the tile that stands before them.
function FF_SR_BuildEdge takes string colour returns framehandle
    local framehandle f = BlzCreateFrame("FFPicture", FF_SR_box, 0, 0)
    local framehandle inside = BlzCreateFrame("FFPicture", f, 0, 0)
    call BlzFrameSetTexture(f, "ReplaceableTextures\\TeamColor\\TeamColor" + colour + ".blp", 0, true)
    call BlzFrameSetSize(f, 122 * FF_UI_PX, 78 * FF_UI_PX)
    call BlzFrameSetTexture(inside, "Textures\\black32.blp", 0, true)
    call FF_FR_Into(inside, f, 2, 2, 118, 74)
    set inside = null
    return f
endfunction

function FF_SR_BuildTile takes integer place, integer x, integer y, trigger clicks returns nothing
    local framehandle f = FF_UI_Button("FFCard", FF_SR_box, "", x, y, 118, 74, clicks)
    set FF_SR_tile[place] = f
    set FF_SR_picture[place] = FF_SC_Picture("FFPicture", f, 38, 6, 42)
    set FF_SR_name[place] = FF_UI_Text("FFSmallCentre", f, "", 2, 47, 114, 22)
    set f = null
endfunction

// Makes a row for every kind, in the same place on every page that shows them.
function FF_SR_Build takes framehandle window, trigger clicks returns nothing
    local integer row = 1
    local integer tile
    local integer y
    set FF_SR_box = BlzCreateFrameByType("FRAME", "FFRows", window, "", 0)
    call FF_FR_Into(FF_SR_box, window, FF_UI_PAGE_LEFT, FF_UI_PAGE_TOP + FF_SR_TOP, FF_UI_PAGE_WIDTH, FF_UI_PAGE_HEIGHT - FF_SR_TOP)
    loop
        exitwhen row > FF_SK_kinds
        set FF_SR_used[row] = FF_SR_BuildEdge("04")
        set row = row + 1
    endloop
    set FF_SR_edge = FF_SR_BuildEdge("05")
    set row = 1
    loop
        exitwhen row > FF_SK_kinds
        set y = 6 + 80 * (row - 1)
        call FF_UI_Text("FFText", FF_SR_box, FF_SK_kindName[row], 0, y, 112, 74)
        set tile = 0
        loop
            exitwhen tile == FF_SR_TILES
            call FF_SR_BuildTile(FF_SR_Place(row, tile), 150 + 122 * tile, y, clicks)
            set tile = tile + 1
        endloop
        set FF_SR_back[row] = FF_UI_Button("FFButton", FF_SR_box, "<", 112, y + 17, 34, 40, clicks)
        set FF_SR_next[row] = FF_UI_Button("FFButton", FF_SR_box, ">", 760, y + 17, 34, 40, clicks)
        set row = row + 1
    endloop
    set FF_SR_note = FF_UI_Text("FFText", FF_SR_box, "", 0, 398, 600, 38)
    set FF_SR_try = FF_UI_Button("FFButton", FF_SR_box, "", 614, 396, 180, 42, clicks)
endfunction
