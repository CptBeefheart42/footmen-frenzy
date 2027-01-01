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

// The frames are made once the game's own interface stands.
function FF_Settings_Build takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_SM_Build()
    call FF_TB_Init()
    if FF_CFG_MENU_USAGE then
        call FF_SU_Init()
    endif
endfunction

function FF_SettingsInit takes nothing returns nothing
    call FF_SO_Init()
    if FF_CFG_MENU_SETTINGS then
        call FF_SS_Init()
        call FF_SH_Init()
        call FF_SE_Init()
        call TimerStart(CreateTimer(), 0.60, false, function FF_Settings_Build)
    endif
    call FF_HK_Init()
endfunction
