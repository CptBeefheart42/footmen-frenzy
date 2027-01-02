// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the buttons "Settings (F9)" and "Skins (F8)" in the top bar.
//
// Settings takes the place of the game's quest log button, Skins that of the food number. Food means nothing here; its
// picture is empty (SupplyIcon in war3mapSkin.txt).
//
// Skins is grey until the skin shop (52z-skins.j) calls FF_TB_EnableSkins and gives FF_TB_skins (a trigger) its action;
// that action runs for every player after a click on the button or the key F8, with GetTriggerPlayer() as in any other event.

globals
    framehandle FF_TB_settingsButton = null
    framehandle FF_TB_skinsButton = null
    trigger FF_TB_skins = null
    boolean FF_TB_skinsReady = false
endglobals

// Lets every player use the Skins button and F8.
function FF_TB_EnableSkins takes nothing returns nothing
    set FF_TB_skinsReady = true
    call BlzFrameSetEnable(FF_TB_skinsButton, true)
endfunction

// Opens or closes the Settings window of a player, on their own screen.
function FF_TB_Settings takes player p returns nothing
    if FF_ES_on then
        return
    endif
    if GetLocalPlayer() == p then
        call FF_UI_Toggle(FF_SM_window)
    endif
endfunction

function FF_TB_OnClick takes nothing returns nothing
    call FF_TB_Settings(GetTriggerPlayer())
endfunction

// A button of the top bar at x inside `over`, one of the bar's own frames.
function FF_TB_Button takes string template, framehandle over, real x returns framehandle
    local framehandle f = BlzCreateSimpleFrame(template, BlzGetOriginFrame(ORIGIN_FRAME_SIMPLE_UI_PARENT, 0), 0)
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, over, FRAMEPOINT_TOPLEFT, x, 0.0)
    // above the bar's own texts, which would show through and catch the mouse
    call BlzFrameSetLevel(f, 10)
    return f
endfunction

function FF_TB_Init takes nothing returns nothing
    local trigger click = CreateTrigger()
    local framehandle quests = BlzGetFrameByName("UpperButtonBarQuestsButton", 0)
    call BlzFrameSetVisible(quests, false)
    set FF_TB_settingsButton = FF_TB_Button("FFTopSettings", quests, 0.0)
    call BlzTriggerRegisterFrameEvent(click, FF_TB_settingsButton, FRAMEEVENT_CONTROL_CLICK)
    call TriggerAddAction(click, function FF_TB_OnClick)
    set FF_TB_skins = CreateTrigger()
    set FF_TB_skinsButton = FF_TB_Button("FFTopSkins", BlzGetFrameByName("ResourceBarFrame", 0), 0.1683)
    call BlzTriggerRegisterFrameEvent(FF_TB_skins, FF_TB_skinsButton, FRAMEEVENT_CONTROL_CLICK)
    call BlzFrameSetEnable(FF_TB_skinsButton, FF_TB_skinsReady)
    set quests = null
    set click = null
endfunction
