// e2e scenario "endscreen" (799X): the end screen (49e-endshow.j) in the real client.
//   1. Debug mode's "-endscreen 3", typed in the chat, shows it with a made-up match. The runner takes a picture of the
//      winners, turns the pages with the arrows on screen and an arrow key, points at the match's picture and clicks a
//      player in the table, with a picture of each page; the page the client is on is recorded every time (`page`).
//   2. "Back to the game", clicked on screen, gives the game back (`back`). Then the show opens and closes
//      FF_ESX_ROUNDS times (`round`): taking the scenes away must not crash the game.
//   3. The bases of teams 2 to 4 fall: team 1 wins for real. 30 seconds later, longer than the map's own end window waits,
//      the show is still up and nobody was sent out (`won`).

globals
    constant integer FF_ESX_ROUNDS = 5
    integer FF_ESX_round = 0
endglobals

// Asks the runner for a series of real inputs and pictures.
function FF_ESX_Do takes string steps, real secs, code next returns nothing
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq " + steps)
    call FF_E2E_After(secs, next)
endfunction

function FF_ESX_Page takes string step returns nothing
    call FF_E2E_Row("page,step=" + step + ",page=" + I2S(FF_ES_page[0]) + ",spot=" + FF_E2E_Bool(FF_EP_spotNow >= 0) + ",who=" + I2S(FF_EP_who) + ",drawn=" + I2S(FF_ES_drawn))
endfunction

function FF_ESX_Won takes nothing returns nothing
    call FF_E2E_Row("won,on=" + FF_E2E_Bool(FF_ES_on) + ",stays=" + FF_E2E_Bool(FF_ES_stays) + ",playing=" + FF_E2E_Bool(GetPlayerSlotState(Player(0)) == PLAYER_SLOT_STATE_PLAYING) + ",winner=" + FF_EV_winner + ",page=" + I2S(FF_ES_page[0]))
    call FF_E2E_Done()
endfunction

function FF_ESX_WonLater takes nothing returns nothing
    call FF_ESX_Do("shot", 6.0, function FF_ESX_Won)
endfunction

function FF_ESX_Win takes nothing returns nothing
    local integer slot = 4
    // the test's client is on the list of the league's bots, whom the map sends out
    call SetPlayerName(Player(0), "Tester")
    loop
        exitwhen slot > 12
        call KillUnit(udg_base[slot])
        set slot = slot + 1
    endloop
    call FF_E2E_After(30.0, function FF_ESX_WonLater)
endfunction

function FF_ESX_Closed takes nothing returns nothing
    call FF_E2E_Row("round,n=" + I2S(FF_ESX_round) + ",on=" + FF_E2E_Bool(FF_ES_on) + ",cast=" + I2S(BlzGroupGetSize(FF_WN_cast)))
    if FF_ESX_round < FF_ESX_ROUNDS then
        call ExecuteFunc("FF_ESX_Round")
    else
        call FF_ESX_Win()
    endif
endfunction

function FF_ESX_Close takes nothing returns nothing
    call ExecuteFunc("FF_ES_Close")
    call FF_E2E_After(6.0, function FF_ESX_Closed)
endfunction

function FF_ESX_Opened takes nothing returns nothing
    call FF_E2E_After(4.0 + FF_ESX_round, function FF_ESX_Close)
endfunction

function FF_ESX_Round takes nothing returns nothing
    set FF_ESX_round = FF_ESX_round + 1
    call FF_E2E_WaitChat("-endscreen " + I2S(ModuloInteger(FF_ESX_round, 4) + 1), function FF_ESX_Opened)
endfunction

function FF_ESX_Back takes nothing returns nothing
    call FF_E2E_Row("back,on=" + FF_E2E_Bool(FF_ES_on) + ",cast=" + I2S(BlzGroupGetSize(FF_WN_cast)))
    call FF_ESX_Round()
endfunction

function FF_ESX_Awards takes nothing returns nothing
    call FF_ESX_Page("awards")
    call FF_ESX_Do("tap 0.782 0.085; wait 5; shot", 14.0, function FF_ESX_Back)
endfunction

function FF_ESX_Player takes nothing returns nothing
    call FF_ESX_Page("player")
    call FF_ESX_Do("tap 0.528 0.085; wait 3; shot", 9.0, function FF_ESX_Awards)
endfunction

function FF_ESX_Stats takes nothing returns nothing
    call FF_ESX_Page("stats")
    call FF_ESX_Do("tap 0.526 0.545; shot", 7.0, function FF_ESX_Player)
endfunction

function FF_ESX_Teams takes nothing returns nothing
    call FF_ESX_Page("teams")
    call FF_ESX_Do("key Right; wait 1; shot", 7.0, function FF_ESX_Stats)
endfunction

function FF_ESX_Return takes nothing returns nothing
    call FF_ESX_Page("return")
    call FF_ESX_Do("tap 0.285 0.085; wait 2; shot", 12.0, function FF_ESX_Teams)
endfunction

function FF_ESX_Match takes nothing returns nothing
    call FF_ESX_Page("match")
    call FF_ESX_Do("tap 0.043 0.085; wait 1; shot", 7.0, function FF_ESX_Return)
endfunction

// The click on the picture leaves the mouse there, so the panel beside it is up.
function FF_ESX_Shown takes nothing returns nothing
    call FF_ESX_Do("wait 4; shot; tap 0.528 0.085; wait 1; shot; tap 0.592 0.390; wait 1; shot", 17.0, function FF_ESX_Match)
endfunction

function FF_ESX_Start takes nothing returns nothing
    set FF_DBG_on = true
    call FF_E2E_WaitChat("-endscreen 3", function FF_ESX_Shown)
endfunction

// The host's game-type dialog: "Pub Game Default", the first of the main map's four buttons.
function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("endscreen")
    call FF_E2E_Active()
    call HeroPick_Register(CreateUnit(Player(0), 'H005', -2600.0, -300.0, 0.0), 1)
    call FF_E2E_After(8.0, function FF_ESX_Start)
endfunction
