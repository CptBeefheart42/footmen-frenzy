// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the Settings window: its pages and what "Reset this page" does.
//
// A page is one line in FF_SM_Build and a function that fills it. project.json switches each page on or off
// ("menu", "pages"); a page that is off has a grey button. Only "Hotkeys" is hidden instead: debug mode shows it.

globals
    integer FF_SM_window = 0
    integer FF_SM_game = 0
    integer FF_SM_hotkeys = 0
    integer FF_SM_endScreen = 0
    framehandle FF_SM_reset = null
    // the zoom of a player who never chose one: the camera of the game
    constant integer FF_SM_ZOOM = 1650
endglobals

// Gives every option on a page of the window its standard value, for the player at this computer.
function FF_SM_ResetPage takes integer page returns nothing
    local integer option = 1
    loop
        exitwhen option > FF_SO_count
        if FF_SC_page[option] == FF_UI_pageFrame[page] then
            call FF_SH_Set(option, FF_SO_standard[option])
        endif
        set option = option + 1
    endloop
    if page == FF_SM_game then
        call zoom_Set(FF_SM_ZOOM)
    endif
endfunction

function FF_SM_OnReset takes nothing returns nothing
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_ReleaseKeys(FF_SM_reset)
        set FF_SU_did[FF_SU_RESET] = true
        call FF_SM_ResetPage(FF_UI_page[FF_SM_window])
        call FF_UI_Turn(FF_UI_page[FF_SM_window])
    endif
endfunction

// "Reset this page" stands only under the pages with options.
function FF_SM_OnTurn takes nothing returns nothing
    local integer option = FF_SO_count
    loop
        exitwhen option == 0 or FF_SC_page[option] == FF_UI_pageFrame[FF_UI_page[FF_SM_window]]
        set option = option - 1
    endloop
    call BlzFrameSetVisible(FF_SM_reset, option > 0)
endfunction

// Fills the page "End screen".
function FF_SM_BuildEndScreen takes framehandle page returns nothing
    call FF_UI_Text("FFHead", page, "End screen", 0, 0, 400, 34)
    call FF_UI_Text("FFText", page, "When the game ends", 0, 34, 440, 42)
    call FF_SC_List(FF_SO_END_SCREEN, "Show the end screen|Leave after 10 seconds", page, 464, 36)
    call FF_UI_Text("FFText", page, FF_UI_GREY + "Only for you|r", 0, 76, 440, 42)
endfunction

// Fills the page "Hotkeys" and lets players open it.
function FF_SM_OpenHotkeys takes nothing returns nothing
    call FF_HP_Build(FF_UI_pageFrame[FF_SM_hotkeys])
    call BlzFrameSetVisible(FF_UI_pageButton[FF_SM_hotkeys], true)
    call FF_SC_ShowAll()
endfunction

function FF_SM_Build takes nothing returns nothing
    local trigger reset = CreateTrigger()
    local integer page
    call FF_UI_Init()
    call FF_SC_Init()
    call FF_IP_Init()
    set FF_SM_window = FF_UI_Window("Settings", "Saved on this computer")
    call TriggerAddAction(reset, function FF_SM_OnReset)
    set FF_SM_reset = FF_UI_Button("FFButton", FF_UI_window[FF_SM_window], "Reset this page", 42, 584, 220, 44, reset)
    call TriggerAddAction(FF_UI_turned, function FF_SM_OnTurn)
    call FF_UI_NavHead(FF_SM_window, "Settings")
    set FF_SM_game = FF_UI_Page(FF_SM_window, "game", "Game", FF_CFG_MENU_PAGES_GAME)
    call FF_GP_Build(FF_UI_pageFrame[FF_SM_game])
    set FF_SM_endScreen = FF_UI_Page(FF_SM_window, "end_screen", "End screen", FF_CFG_MENU_PAGES_END_SCREEN)
    call FF_SM_BuildEndScreen(FF_UI_pageFrame[FF_SM_endScreen])
    set FF_SM_hotkeys = FF_UI_Page(FF_SM_window, "hotkeys", "Hotkeys", true)
    call BlzFrameSetVisible(FF_UI_pageButton[FF_SM_hotkeys], false)
    call FF_UI_NavHead(FF_SM_window, "Info")
    call FF_UI_Page(FF_SM_window, "library", "Library", FF_CFG_MENU_PAGES_LIBRARY)
    set page = FF_UI_Page(FF_SM_window, "commands", "Commands", FF_CFG_MENU_PAGES_COMMANDS)
    call FF_IP_Commands(page)
    set page = FF_UI_Page(FF_SM_window, "whats_new", "What's new", FF_CFG_MENU_PAGES_WHATS_NEW)
    call FF_IP_News(page)
    set page = FF_UI_Page(FF_SM_window, "credits", "Credits", FF_CFG_MENU_PAGES_CREDITS)
    call FF_IP_Credits(page)
    set reset = null
endfunction
