// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): starts the map's own addons.
//
// The build calls FF_MapInit right after the league addons' FF_Init.
function FF_MapInit takes nothing returns nothing
    call FF_MM_Init()
    call FF_MA_Init()
    call FF_LG_Init()
    call FF_OM_Init()
    call ExecuteFunc("FF_ES_Init")
    call FF_DBG_Init()
    call FF_SettingsInit()
    call FF_SkinsInit()
endfunction
