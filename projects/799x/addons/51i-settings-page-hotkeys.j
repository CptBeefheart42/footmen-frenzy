// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "Hotkeys" of the Settings window.
//
// One button per key; 51g-settings-controls.j waits for the new key and 51o-settings-hotkeys.j uses the keys.

// A line with a label and the key button of an option.
function FF_HP_Row takes framehandle page, integer option, string label, integer x, integer y, integer w returns nothing
    call FF_UI_Text("FFText", page, label, x, y, w - 136, 42)
    call FF_SC_Key(option, page, x + w - 128, y + 2, 128)
endfunction

// Fills the page.
function FF_HP_Build takes framehandle page returns nothing
    local integer i = 0
    call FF_UI_Text("FFText", page, FF_UI_GREY + "Click a key, then press the new one. Backspace: standard key.|r", 0, 0, 794, 28)
    set FF_SC_keyNote = FF_UI_Text("FFText", page, "", 0, 28, 794, 28)
    call FF_UI_Text("FFHead", page, "Hero skills", 0, 62, 300, 34)
    loop
        exitwhen i == 4
        call FF_HP_Row(page, FF_SO_HERO_KEYS + i, "Skill " + I2S(i + 1), 0, 96 + 42 * i, 300)
        set i = i + 1
    endloop
    call FF_UI_Text("FFHead", page, "Items", 340, 62, 400, 34)
    set i = 0
    loop
        exitwhen i == 6
        call FF_HP_Row(page, FF_SO_HERO_KEYS + 4 + i, "Item " + I2S(i + 1), 340 + 236 * ModuloInteger(i, 2), 96 + 42 * (i / 2), 218)
        set i = i + 1
    endloop
    call FF_UI_Text("FFHead", page, "Map", 0, 282, 400, 34)
    call FF_HP_Row(page, FF_SO_KEY_POOL, "Send gold to a teammate", 0, 316, 383)
    call FF_HP_Row(page, FF_SO_KEY_SUMMONS, "Select my summons", 411, 316, 383)
    call FF_HP_Row(page, FF_SO_KEY_CLEAR, "Clear the messages", 0, 358, 383)
endfunction
