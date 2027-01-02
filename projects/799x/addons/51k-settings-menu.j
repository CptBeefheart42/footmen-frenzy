// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the Settings window: its pages and what "Reset" does.
//
// A page is one line in FF_SM_Build and a function that fills it. project.json switches each page on or off
// ("menu", "pages"); a page that is off has a grey button.

globals
    integer FF_SM_window = 0
    integer FF_SM_game = 0
    integer FF_SM_hotkeys = 0
    integer FF_SM_endScreen = 0
    boolean FF_SM_hotkeysBuilt = false
    framehandle FF_SM_reset = null
    // the zoom of a player who never chose one: the camera of the game
    constant integer FF_SM_ZOOM = 1650
endglobals

// "Reset this page" stands only under the pages with options.
function FF_SM_OnTurn takes nothing returns nothing
    local integer page = FF_UI_page[FF_SM_window]
    call BlzFrameSetVisible(FF_SM_reset, page == FF_SM_game or page == FF_SM_hotkeys or page == FF_SM_endScreen)
endfunction

// Resets the options of the open page on this player's computer. Skins are no settings: they stay on.
function FF_SM_OnReset takes nothing returns nothing
    local integer option = 1
    local integer page
    local boolean keys
    if GetLocalPlayer() == GetTriggerPlayer() then
        call FF_UI_Release(FF_SM_reset)
        set FF_SU_did[FF_SU_RESET] = true
        set page = FF_UI_page[FF_SM_window]
        if page == FF_SM_endScreen then
            call FF_SH_Set(FF_SO_END_SCREEN, FF_SO_standard[FF_SO_END_SCREEN])
        else
            set keys = page == FF_SM_hotkeys
            loop
                exitwhen option > FF_SO_count
                if (FF_SO_values[option] == FF_SO_ANY_KEY) == keys and not FF_SO_IsSkin(option) and option != FF_SO_END_SCREEN then
                    call FF_SH_Set(option, FF_SO_standard[option])
                endif
                set option = option + 1
            endloop
            if not keys then
                call zoom_Set(FF_SM_ZOOM)
            endif
        endif
        call FF_UI_Turn(FF_UI_page[FF_SM_window])
    endif
endfunction

// Fills the "End screen" page.
function FF_SM_BuildEndScreen takes framehandle page returns nothing
    call FF_UI_Text("FFHead", page, "End screen", 0, 0, 400, 34)
    call FF_UI_Text("FFText", page, "When the game ends", 0, 34, 440, 42)
    call FF_SC_List(FF_SO_END_SCREEN, "Show the end screen|Leave after 10 seconds", page, 464, 36)
    call FF_UI_Text("FFText", page, FF_UI_GREY + "Only for you|r", 0, 76, 440, 42)
endfunction

// Builds and shows the Hotkeys page when enabled mid-game (e.g. in -debug mode).
function FF_SM_EnableHotkeys takes nothing returns nothing
    if FF_SM_hotkeys == 0 or FF_SM_hotkeysBuilt then
        return
    endif
    set FF_SM_hotkeysBuilt = true
    call FF_HP_Build(FF_UI_pageFrame[FF_SM_hotkeys])
    call BlzFrameSetVisible(FF_UI_pageButton[FF_SM_hotkeys], true)
    call BlzFrameSetEnable(FF_UI_pageButton[FF_SM_hotkeys], true)
    call FF_SC_ShowAll()
endfunction

function FF_SM_Build takes nothing returns nothing
    local trigger reset = CreateTrigger()
    local integer page
    call FF_UI_Init()
    call FF_SC_Init()
    call FF_NEWS_Init()
    set FF_SM_window = FF_UI_Window("Settings", "Saved on this computer")
    call TriggerAddAction(reset, function FF_SM_OnReset)
    set FF_SM_reset = FF_UI_Button("FFButton", FF_UI_window[FF_SM_window], "Reset this page", 42, 584, 220, 44, reset)
    call TriggerAddAction(FF_UI_turned, function FF_SM_OnTurn)
    call FF_UI_NavHead(FF_SM_window, "Settings")
    set FF_SM_game = FF_UI_Page(FF_SM_window, "Game", FF_CFG_MENU_PAGES_GAME)
    call FF_GP_Build(FF_UI_pageFrame[FF_SM_game])
    set FF_SM_hotkeys = FF_UI_Page(FF_SM_window, "Hotkeys", FF_CFG_MENU_PAGES_HOTKEYS)
    if FF_CFG_MENU_PAGES_HOTKEYS then
        set FF_SM_hotkeysBuilt = true
        call FF_HP_Build(FF_UI_pageFrame[FF_SM_hotkeys])
    else
        set FF_UI_navY[FF_SM_window] = FF_UI_navY[FF_SM_window] - 42
        call BlzFrameSetText(FF_UI_pageButton[FF_SM_hotkeys], "Hotkeys")
        call BlzFrameSetVisible(FF_UI_pageButton[FF_SM_hotkeys], false)
    endif
    set FF_SM_endScreen = FF_UI_Page(FF_SM_window, "End screen", FF_CFG_MENU_PAGES_END_SCREEN)
    if FF_CFG_MENU_PAGES_END_SCREEN then
        call FF_SM_BuildEndScreen(FF_UI_pageFrame[FF_SM_endScreen])
    endif
    call FF_UI_NavHead(FF_SM_window, "Info")
    call FF_UI_Page(FF_SM_window, "Library", FF_CFG_MENU_PAGES_LIBRARY)
    set page = FF_UI_Page(FF_SM_window, "Commands", FF_CFG_MENU_PAGES_COMMANDS)
    call FF_IP_Commands(FF_UI_pageFrame[page])
    set page = FF_UI_Page(FF_SM_window, "What's new", FF_CFG_MENU_PAGES_WHATS_NEW)
    call FF_IP_News(page)
    set page = FF_UI_Page(FF_SM_window, "Credits", FF_CFG_MENU_PAGES_CREDITS)
    call FF_IP_Credits(FF_UI_pageFrame[page])
    if not FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_UI_Put(FF_UI_pageButton[FF_SM_hotkeys], FF_UI_window[FF_SM_window], 42, FF_UI_navY[FF_SM_window], 200, 40)
    endif
    set reset = null
endfunction
