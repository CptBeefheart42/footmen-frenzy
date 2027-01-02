// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the Skins window (the button "Skins" in the top bar, F8).
//
//   General         the skins all heroes wear that have none of their own
//   Custom heroes   the table of all heroes; a click on one opens its own skins
//   How it works    the help
//
// The same rows of skins (52f-skins-rows.j) serve General and every hero. Every player sees the whole shop. What is open
// below is this player's own and differs from computer to computer.

globals
    integer FF_SW_window = 0
    integer FF_SW_general = 0
    integer FF_SW_heroes = 0
    // the count of heroes with their own skins, on the button of their page
    framehandle FF_SW_count = null
    trigger FF_SW_clicks = null
    // the head of a hero's page
    framehandle FF_SW_head = null
    framehandle FF_SW_back = null
    framehandle FF_SW_portrait = null
    framehandle FF_SW_name = null
    framehandle FF_SW_about = null
    framehandle FF_SW_reset = null
    // on this player's screen: the hero whose skins are open, 0 for none
    integer FF_SW_hero = 0
endglobals

// The head of the page of the open hero.
function FF_SW_ShowHead takes nothing returns nothing
    local boolean own = FF_SK_HasOwn(FF_SR_Me(), FF_SW_hero)
    call BlzFrameSetTexture(FF_SW_portrait, BlzGetAbilityIcon(FF_SK_heroType[FF_SW_hero]), 0, true)
    call BlzFrameSetText(FF_SW_name, GetObjectName(FF_SK_heroType[FF_SW_hero]))
    if own then
        call BlzFrameSetText(FF_SW_about, FF_UI_GREY + "Has its own skins|r")
    else
        call BlzFrameSetText(FF_SW_about, FF_UI_GREY + "Wears the general skins|r")
    endif
    call BlzFrameSetVisible(FF_SW_reset, own)
endfunction

// Fills the window on this player's screen; does nothing while it is closed.
function FF_SW_Show takes nothing returns nothing
    local integer page = FF_UI_page[FF_SW_window]
    local boolean one = page == FF_SW_heroes and FF_SW_hero > 0
    if FF_UI_shown != FF_SW_window then
        return
    endif
    call BlzFrameSetText(FF_SW_count, "")
    if FF_SK_ownSets[FF_SR_Me()] > 0 then
        call BlzFrameSetText(FF_SW_count, FF_UI_GOLD + I2S(FF_SK_ownSets[FF_SR_Me()]) + "|r")
    endif
    call BlzFrameSetVisible(FF_SR_box, one or page == FF_SW_general)
    call BlzFrameSetVisible(FF_SW_head, one)
    call BlzFrameSetVisible(FF_HT_page, not one)
    if one then
        call FF_SW_ShowHead()
        call FF_SR_Show(FF_SW_hero)
    elseif page == FF_SW_general then
        call FF_SR_Show(0)
    elseif page == FF_SW_heroes then
        call FF_HT_Show()
    endif
endfunction

// The window or a page was opened: each starts at its beginning.
function FF_SW_OnTurn takes nothing returns nothing
    set FF_SW_hero = 0
    set FF_SR_picked = 0
    call FF_SW_Show()
endfunction

// A click on this player's screen.
function FF_SW_Clicked takes framehandle f returns nothing
    call FF_ReleaseKeys(f)
    if f == FF_SW_back then
        set FF_SW_hero = 0
    elseif f == FF_SW_reset then
        call FF_SF_Set(FF_SW_hero, "")
    elseif FF_HT_Clicked(f) > 0 then
        set FF_SW_hero = FF_HT_Clicked(f)
        set FF_SR_picked = 0
    else
        call FF_SR_Clicked(f)
    endif
    call FF_SW_Show()
endfunction

function FF_SW_OnClick takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_SW_Clicked(BlzGetTriggerFrame())
    endif
endfunction

// The button in the top bar or F8.
function FF_SW_OnOpen takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_UI_Toggle(FF_SW_window)
    endif
endfunction

// ---- the parts of the window

function FF_SW_BuildHead takes framehandle page returns nothing
    local framehandle f = BlzCreateFrameByType("FRAME", "FFHeroHead", page, "", 0)
    call FF_FR_Into(f, page, 0, 0, FF_UI_PAGE_WIDTH, 50)
    set FF_SW_head = f
    set FF_SW_back = FF_UI_Button("FFButton", f, "Back", 0, 3, 100, 42, FF_SW_clicks)
    set FF_SW_portrait = FF_SC_Picture("FFPicture", f, 114, 0, 48)
    set FF_SW_name = FF_UI_Text("FFHead", f, "", 174, -2, 400, 28)
    set FF_SW_about = FF_UI_Text("FFSmall", f, "", 174, 24, 420, 24)
    set FF_SW_reset = FF_UI_Button("FFButton", f, "Reset this hero", 604, 3, 190, 42, FF_SW_clicks)
    set f = null
endfunction

// Makes the window and switches the button in the top bar on; after the Settings window and the top bar.
function FF_SW_Build takes nothing returns nothing
    local framehandle window
    local integer page
    set FF_SW_window = FF_UI_Window("Skins", "Only for looks. Nothing here changes the fight.")
    set window = FF_UI_window[FF_SW_window]
    set FF_SW_clicks = CreateTrigger()
    call TriggerAddAction(FF_SW_clicks, function FF_SW_OnClick)
    set FF_SW_general = FF_UI_Page(FF_SW_window, "skins", "General", true)
    call FF_UI_Text("FFText", FF_UI_pageFrame[FF_SW_general], FF_UI_GREY + "What all your heroes wear, except those with their own skins|r", 0, 2, 794, 44)
    set FF_SW_heroes = FF_UI_Page(FF_SW_window, "skins_heroes", "Custom heroes", true)
    set FF_SW_count = FF_UI_Text("FFNote", FF_UI_pageButton[FF_SW_heroes], "", 110, 0, 76, 40)
    call FF_HT_Build(FF_UI_pageFrame[FF_SW_heroes], FF_SW_clicks)
    call FF_SW_BuildHead(FF_UI_pageFrame[FF_SW_heroes])
    set FF_UI_navY[FF_SW_window] = 526
    set page = FF_UI_Page(FF_SW_window, "skins_help", "How it works", true)
    call FF_SI_Build(FF_UI_pageFrame[page])
    call FF_SR_Build(window, FF_SW_clicks)
    call FF_SC_Check(FF_SO_SKIN_OTHERS, window, 42, 588)
    call FF_UI_Text("FFText", window, "Show other players' skins", 90, 584, 500, 44)
    call TriggerAddAction(FF_UI_turned, function FF_SW_OnTurn)
    call TriggerAddAction(FF_SK_changed, function FF_SW_Show)
    call TriggerAddAction(FF_TB_skins, function FF_SW_OnOpen)
    call FF_TB_EnableSkins()
    set window = null
endfunction
