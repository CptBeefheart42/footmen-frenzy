// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): starts the players' settings.
//
// The parts, each in its own file:
//   51a  names of the keys              51b  the list of options        51c  the files on the player's computer
//   51d  what options do in the game    51e  sending options            51f  a window with pages
//   51g  parts that show an option      51h  page "Game"                51i  page "Hotkeys"
//   51j  the info pages                 51k  the Settings window        51l  the top bar
//   51m  using an item                 51n  counting what is used     51o  the keys
//   51fa putting the player's selection away and back
//
// project.json switches the whole menu and each of its pages on or off ("menu"). Without the menu every option has its
// standard value, no file is read, and the game's quest log is back; the keys F2 and F3 work all the same.

// Closes Settings/Skins windows and hides top-bar buttons while the End Screen is shown.
function FF_Settings_HideForEndScreen takes nothing returns nothing
    if FF_UI_shown > 0 then
        call FF_UI_Show(0)
    endif
    if FF_TB_settingsButton != null then
        call BlzFrameSetVisible(FF_TB_settingsButton, false)
    endif
    if FF_TB_skinsButton != null then
        call BlzFrameSetVisible(FF_TB_skinsButton, false)
    endif
endfunction

// Restores top-bar buttons when leaving the End Screen in debug mode.
function FF_Settings_ShowAfterEndScreen takes nothing returns nothing
    if FF_TB_settingsButton != null then
        call BlzFrameSetVisible(FF_TB_settingsButton, true)
    endif
    if FF_TB_skinsButton != null then
        call BlzFrameSetVisible(FF_TB_skinsButton, true)
    endif
endfunction

// Lets every player choose and use their own keys; once, when there is a Settings window.
function FF_Settings_OpenKeys takes nothing returns nothing
    if FF_SM_window > 0 and not FF_SO_ownKeys then
        call FF_SH_EnableKeys()
        call FF_HK_EnableOwnKeys()
        call FF_SM_OpenHotkeys()
    endif
endfunction

// The frames are made once the game's own interface stands.
function FF_Settings_Build takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_SM_Build()
    call FF_TB_Init()
    if FF_CFG_MENU_PAGES_HOTKEYS or FF_DBG_on then
        call FF_Settings_OpenKeys()
    endif
endfunction

function FF_SettingsInit takes nothing returns nothing
    call FF_SO_Init()
    if FF_CFG_MENU_SETTINGS then
        call FF_SS_Init()
        call FF_SH_Init()
        call FF_SE_Init()
        call TimerStart(CreateTimer(), 0.60, false, function FF_Settings_Build)
        if FF_CFG_MENU_USAGE then
            // after every window: the pages are counted too
            call TimerStart(CreateTimer(), 1.00, false, function FF_SU_Init)
        endif
    endif
    call FF_HK_Init()
endfunction
