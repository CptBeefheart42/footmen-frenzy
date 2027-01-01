// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Game" of the Settings window: camera, pooling, votes.
//
// The zoom is the one of the slider beside the minimap and the chat command -zoom (zoom_Set in war3map.j), so it is no
// option of the list; the mouse wheel's row is grey: the game does not tell a map about the wheel over the battlefield.

globals
    framehandle FF_GP_zoom = null
    framehandle FF_GP_zoomText = null
endglobals

// Shows the player's zoom on their own screen.
function FF_GP_ShowZoom takes nothing returns nothing
    call BlzFrameSetValue(FF_GP_zoom, zoom_Get())
    call BlzFrameSetText(FF_GP_zoomText, I2S(zoom_Get()))
endfunction

function FF_GP_OnZoom takes nothing returns nothing
    local integer zoom = R2I(BlzGetTriggerFrameValue() + 0.5)
    if GetLocalPlayer() == GetTriggerPlayer() and FF_UI_shown > 0 and zoom != zoom_Get() then
        call zoom_Set(zoom)
        call BlzFrameSetText(FF_GP_zoomText, I2S(zoom))
    endif
endfunction

function FF_GP_Camera takes framehandle page returns nothing
    local trigger slide = CreateTrigger()
    local framehandle wheel
    call FF_UI_Text("FFHead", page, "Camera", 0, 0, 400, 34)
    call FF_UI_Text("FFText", page, "Zoom", 0, 34, 440, 42)
    set FF_GP_zoom = BlzCreateFrame("FFSlider", page, 0, 0)
    call FF_UI_Put(FF_GP_zoom, page, 464, 45, 260, 21)
    call BlzFrameSetMinMaxValue(FF_GP_zoom, 1400.0, 4500.0)
    call BlzFrameSetStepSize(FF_GP_zoom, 1.0)
    call BlzTriggerRegisterFrameEvent(slide, FF_GP_zoom, FRAMEEVENT_SLIDER_VALUE_CHANGED)
    call TriggerAddAction(slide, function FF_GP_OnZoom)
    set FF_GP_zoomText = FF_UI_Text("FFNote", page, "", 730, 34, 64, 42)
    call FF_UI_Text("FFText", page, FF_UI_GREY + "Mouse wheel zoom (later)|r", 0, 76, 440, 42)
    set wheel = BlzCreateFrame("FFCheckBox", page, 0, 0)
    call FF_UI_Put(wheel, page, 464, 79, 36, 36)
    call BlzFrameSetEnable(wheel, false)
    call FF_UI_Text("FFText", page, "Camera when I watch", 0, 118, 440, 42)
    call FF_SC_List(FF_SO_CAMERA_OBSERVER, "I move it|Automatic", page, 464, 120)
    set slide = null
    set wheel = null
endfunction

function FF_GP_Pooling takes framehandle page returns nothing
    call FF_UI_Text("FFHead", page, "Gold pooling", 0, 172, 400, 34)
    call FF_UI_Text("FFText", page, "Open the pool menu for me", 0, 206, 440, 42)
    call FF_SC_Check(FF_SO_POOL_MENU, page, 464, 209)
    call FF_UI_Text("FFText", page, "Gold I keep", 0, 248, 440, 42)
    call FF_SC_List(FF_SO_POOL_KEEP, "0|50|150|250|500", page, 464, 250)
endfunction

function FF_GP_Votes takes framehandle page returns nothing
    call FF_UI_Text("FFHead", page, "My vote (Public games)", 0, 302, 400, 34)
    call FF_UI_Text("FFText", page, "Pooling", 0, 336, 440, 42)
    call FF_SC_List(FF_SO_VOTE_POOL, "Ask me|On|Off", page, 464, 338)
    call FF_UI_Text("FFText", page, "Heroes", 0, 378, 440, 42)
    call FF_SC_List(FF_SO_VOTE_HEROES, "Ask me|Single Draft|All Pick|All Random", page, 464, 380)
endfunction

// Fills the page.
function FF_GP_Build takes framehandle page returns nothing
    call FF_GP_Camera(page)
    call FF_GP_Pooling(page)
    call FF_GP_Votes(page)
    call TriggerAddAction(FF_UI_turned, function FF_GP_ShowZoom)
    call TriggerAddAction(zoom_settled, function FF_GP_ShowZoom)
endfunction
