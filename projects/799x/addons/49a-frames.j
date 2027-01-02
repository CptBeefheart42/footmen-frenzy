// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): panels, texts and buttons for the end screen's pages (49d-endpages.j).
//
// Everything is placed in the points of a 1920 x 1080 screen. The game lets panels stand only in the middle 4:3 part of
// the screen, which is 240 to 1680 of these points from the left; there one point is 1/1800 of the game's own unit.
// The colours are small one-coloured pictures (tools/endscreen/make_skin.py).

globals
    constant string FF_FR_INK = "war3mapImported\\ffink.blp"
    constant string FF_FR_PANEL = "war3mapImported\\ffpanel.blp"
    constant string FF_FR_RAISED = "war3mapImported\\ffraised.blp"
    constant string FF_FR_BUTTON = "war3mapImported\\ffbutton.blp"
    constant string FF_FR_TRACK = "war3mapImported\\fftrack.blp"
    constant string FF_FR_MINE = "war3mapImported\\ffmine.blp"
    constant string FF_FR_MINE2 = "war3mapImported\\ffmine2.blp"
    constant string FF_FR_GREEN = "war3mapImported\\ffgreen.blp"
    constant string FF_FR_BEST = "war3mapImported\\ffbest.blp"
    constant string FF_FR_TIER = "war3mapImported\\fftier.blp"
    constant string FF_FR_LEVEL = "war3mapImported\\fflevel.blp"
    constant string FF_FR_SHADE = "war3mapImported\\ffshade.blp"
    constant string FF_FR_GREY = "ReplaceableTextures\\TeamColor\\TeamColor08.blp"
    // the texts' colours
    constant string FF_FR_WHITE = "|cffffffff"
    constant string FF_FR_SOFT = "|cffcdd4ce"
    constant string FF_FR_DIM = "|cff98a19b"
    constant string FF_FR_OFF = "|cff5d6762"
    constant string FF_FR_DARK = "|cff070909"
    constant string FF_FR_RED = "|cffff8f93"
    constant string FF_FR_LIME = "|cff5fd08a"
    constant string FF_FR_SKY = "|cff8fd3e8"
    // every frame gets its own number
    integer FF_FR_n = 0
    trigger FF_FR_clicks = null
    trigger FF_FR_wheels = null
endglobals

// 0 before the start, 1 after `length` seconds, and quick at first, slow at the end in between.
function FF_FR_Ease takes real clock, real length returns real
    local real t = RMaxBJ(0.0, RMinBJ(1.0, clock / length))
    return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)
endfunction

// Places a frame's upper left corner and its size.
function FF_FR_Put takes framehandle f, real x, real y, real w, real h returns nothing
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, (x - 240.0) / 1800.0, 0.6 - y / 1800.0)
    call BlzFrameSetSize(f, w / 1800.0, h / 1800.0)
endfunction

// Places a frame inside another one, which takes it along when it moves.
function FF_FR_Into takes framehandle f, framehandle holder, real x, real y, real w, real h returns nothing
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, holder, FRAMEPOINT_TOPLEFT, x / 1800.0, -y / 1800.0)
    call BlzFrameSetSize(f, w / 1800.0, h / 1800.0)
endfunction

function FF_FR_Make takes string kind, framehandle parent, string template returns framehandle
    set FF_FR_n = FF_FR_n + 1
    return BlzCreateFrameByType(kind, "FFEnd" + I2S(FF_FR_n), parent, template, 0)
endfunction

// An empty frame that shows and hides everything made with it as the parent. It is a mere point; its children have places
// of their own.
function FF_FR_Holder takes framehandle parent returns framehandle
    local framehandle f = FF_FR_Make("FRAME", parent, "")
    call FF_FR_Put(f, 240.0, 0.0, 1.0, 1.0)
    return f
endfunction

function FF_FR_Box takes framehandle parent, real x, real y, real w, real h, string texture returns framehandle
    local framehandle f = FF_FR_Make("BACKDROP", parent, "")
    call FF_FR_Put(f, x, y, w, h)
    call BlzFrameSetTexture(f, texture, 0, true)
    return f
endfunction

// A text in the middle of its height; `align` is TEXT_JUSTIFY_LEFT, _CENTER or _RIGHT. The game ignores BlzFrameSetFont, so
// font and size come from a template of FFEnd.fdf: "Head" for headings, "Body" and "Bold" for the rest, and the size.
function FF_FR_Text takes framehandle parent, real x, real y, real w, real h, string template, textaligntype align returns framehandle
    local framehandle f = FF_FR_Make("TEXT", parent, "FFEnd" + template)
    call FF_FR_Put(f, x, y, w, h)
    call BlzFrameSetTextAlignment(f, TEXT_JUSTIFY_MIDDLE, align)
    call BlzFrameSetEnable(f, false)
    return f
endfunction

function FF_FR_Write takes framehandle f, string color, string text returns nothing
    call BlzFrameSetText(f, color + text + "|r")
endfunction

// A place to click, without a look of its own; it lights up under the mouse. It hangs on the game's own interface: the
// mouse does not reach the frames below ConsoleUIBackdrop, where the pages are.
function FF_FR_Button takes real x, real y, real w, real h returns framehandle
    local framehandle f = FF_FR_Make("BUTTON", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), "ScoreScreenTabButtonTemplate")
    call FF_FR_Put(f, x, y, w, h)
    call BlzTriggerRegisterFrameEvent(FF_FR_clicks, f, FRAMEEVENT_CONTROL_CLICK)
    return f
endfunction

// A place that shows another frame while the mouse is over it. A click there does nothing and takes nothing.
function FF_FR_Spot takes real x, real y, real w, real h, framehandle shown returns framehandle
    local framehandle f = FF_FR_Make("FRAME", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), "")
    call FF_FR_Put(f, x, y, w, h)
    call BlzFrameSetTooltip(f, shown)
    return f
endfunction

// The number of a player's colour: 0 is red.
function FF_FR_ColorOf takes integer slot returns integer
    return GetHandleId(GetPlayerColor(Player(slot - 1)))
endfunction

// The colour of a player, as a picture.
function FF_FR_Color takes integer slot returns string
    return "ReplaceableTextures\\TeamColor\\TeamColor" + FF_Pad2(FF_FR_ColorOf(slot)) + ".blp"
endfunction

// Whether black writing reads better than white on a player's colour: teal, yellow, orange, pink, grey, light blue.
function FF_FR_DarkOn takes integer slot returns boolean
    local integer color = FF_FR_ColorOf(slot)
    return color == 2 or (color >= 4 and color <= 9)
endfunction

// 12345 as "12,345".
function FF_FR_Number takes integer n returns string
    local string rest
    if n < 0 then
        return "-" + FF_FR_Number(-n)
    elseif n < 1000 then
        return I2S(n)
    endif
    set rest = I2S(ModuloInteger(n, 1000))
    loop
        exitwhen StringLength(rest) >= 3
        set rest = "0" + rest
    endloop
    return FF_FR_Number(n / 1000) + "," + rest
endfunction

// 14300 as "14.3k", 550 as "550".
function FF_FR_Short takes integer n returns string
    local integer tenths
    if n < 0 then
        return "-" + FF_FR_Short(-n)
    elseif n < 1000 then
        return I2S(n)
    endif
    set tenths = (n + 50) / 100
    if n >= 100000 or ModuloInteger(tenths, 10) == 0 then
        return I2S(tenths / 10) + "k"
    endif
    return I2S(tenths / 10) + "." + I2S(ModuloInteger(tenths, 10)) + "k"
endfunction

// Seconds as "41:18".
function FF_FR_Clock takes integer seconds returns string
    return I2S(seconds / 60) + ":" + FF_Pad2(ModuloInteger(seconds, 60))
endfunction

function FF_FR_Nth takes integer n returns string
    if n == 1 then
        return "1st"
    elseif n == 2 then
        return "2nd"
    elseif n == 3 then
        return "3rd"
    endif
    return I2S(n) + "th"
endfunction
