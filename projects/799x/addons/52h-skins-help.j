// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the page "How it works" of the Skins window, in very simple words.

globals
    integer FF_SI_cards = 0
    // the picture of the card added last
    framehandle FF_SI_picture = null
endglobals

// The picture of a skin to show what the shop has: the first one that belongs to somebody.
function FF_SI_Example takes nothing returns string
    local integer skin = 1
    loop
        exitwhen skin == FF_SK_count or FF_SK_group[skin] > 0
        set skin = skin + 1
    endloop
    return FF_SK_picture[skin]
endfunction

// Adds a card with a picture, a heading and one or two short sentences; three stand side by side. Returns the card.
function FF_SI_Card takes framehandle page, string picture, string title, string text returns framehandle
    local framehandle f = BlzCreateFrame("FFListPanel", page, 0, 0)
    local framehandle part
    call FF_UI_Put(f, page, 268 * ModuloInteger(FF_SI_cards, 3), 222 * (FF_SI_cards / 3), 258, 212)
    set FF_SI_cards = FF_SI_cards + 1
    set FF_SI_picture = FF_SC_Picture("FFPicture", f, 18, 18, 60)
    call BlzFrameSetTexture(FF_SI_picture, picture, 0, true)
    call FF_UI_Text("FFHead", f, title, 90, 16, 156, 64)
    set part = FF_UI_Text("FFText", f, text, 18, 92, 224, 108)
    call BlzFrameSetTextAlignment(part, TEXT_JUSTIFY_TOP, TEXT_JUSTIFY_LEFT)
    set part = null
    return f
endfunction

function FF_SI_Build takes framehandle page returns nothing
    local framehandle f
    call FF_SI_Card(page, FF_SI_Example(), "Only for looks", "A skin does not make your hero stronger or weaker.")
    call FF_SI_Card(page, BlzGetAbilityIcon('H008'), "For all heroes", "Open \"General\" and click a skin. All your heroes wear it.")
    call FF_SI_Card(page, BlzGetAbilityIcon('H00A'), "For one hero", "Open \"Custom heroes\", click the hero, then a skin. Only this hero wears it.")
    set f = FF_SI_Card(page, BlzGetAbilityIcon('H00A'), "The tick", "This hero has its own skins. \"General\" does not count for it.")
    call FF_SC_Picture("FFCheckMark", FF_SC_Picture("FFTickBox", f, 52, 52, 28), 0, 0, 28)
    call FF_SI_Card(page, "ReplaceableTextures\\CommandButtons\\BTNCancel.blp", "Changed your mind?", "Open the hero and click \"Reset this hero\". \"General\" counts for it again.")
    call FF_SI_Card(page, FF_SI_Example(), "Dim means locked", "Click it to see whom it is for. You can try it on. Only you see that.")
    call BlzFrameSetAlpha(FF_SI_picture, 110)
    call FF_UI_Text("FFCentre", page, "Everything is saved by itself, also for your next games.", 0, 448, 794, 38)
    set f = null
endfunction
