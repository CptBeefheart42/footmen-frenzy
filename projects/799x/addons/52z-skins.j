// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): starts the skin shop.
//
// The parts, each in its own file:
//   52a  the skins and who owns them    52b  the heroes                 52c  which skins a hero wears
//   52d  the own sets: file, sending    52e  veils, a kind of skin      52f  rows of skins
//   52g  the table of heroes            52h  the help                   52i  the Skins window
//
// It uses the window, the files and the sending of the settings menu (51*), so it is off when that is off. project.json
// switches it on its own, too ("menu", "skins"); then nobody wears a skin and the button in the top bar stays grey.

// After the settings menu has made its window and the top bar (0.60 s).
function FF_Skins_Build takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_SW_Build()
endfunction

// The moment the game begins: the map has its roster of heroes by then.
function FF_Skins_Start takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_SK_InitHeroes()
    call FF_SF_Init()
    call FF_VL_Init()
endfunction

function FF_SkinsInit takes nothing returns nothing
    if FF_CFG_MENU_SETTINGS and FF_CFG_MENU_SKINS then
        call FF_SK_InitList()
        call FF_SK_InitChoice()
        call TimerStart(CreateTimer(), 0.00, false, function FF_Skins_Start)
        call TimerStart(CreateTimer(), 0.70, false, function FF_Skins_Build)
    endif
endfunction
