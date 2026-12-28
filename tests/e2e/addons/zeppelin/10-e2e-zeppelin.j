// e2e scenario "zeppelin" (799X): an ally's hero never gets stuck in a zeppelin. The client (slot 1) owns the
// zeppelin, the hero is slot 2's (a computer teammate); the engine does the loading and unloading.
//   ride     control shared: the hero is still aboard after 5 s
//   untick   the runner unticks "Share Units" for slot 2 in the Allies menu and accepts: the hero gets out
//   board    control still not shared: the zeppelin is ordered to load the hero, then the hero to board; the engine
//            lets no ally's hero aboard, so there is no `boarded` record
//   edge     control shared, aboard, the zeppelin over a black area where the engine refuses to unload, then control
//            no longer shared: the hero gets out where they boarded
//   own      the client's own hero rides on
// Each step records whether the hero is aboard, how long it took to get out, where hero and zeppelin are, and whether
// the hero is alive and walks on order (`zeppelin,step=...`).

globals
    unit FF_E2E_zpShip = null
    unit FF_E2E_zpHero = null
    string FF_E2E_zpStep = ""
    integer FF_E2E_zpTicks = 0
    code FF_E2E_zpNext = null
    real FF_E2E_zpX = 0.0
    // Allies menu (fractions of the 4:3 UI area): slot 2's "Share Units" box in the first row, then Accept
    constant string FF_E2E_ZP_UNTICK = "wait 1; shot; tap 0.6056 0.2063; shot; tap 0.419 0.7597; wait 1; shot"
    constant real FF_E2E_ZP_HOME_X = -300.0
    constant real FF_E2E_ZP_HOME_Y = -900.0
endglobals

function FF_E2E_ZpRow takes nothing returns nothing
    call FF_E2E_Row("zeppelin,step=" + FF_E2E_zpStep + ",aboard=" + FF_E2E_Bool(IsUnitLoaded(FF_E2E_zpHero)) + ",ticks=" + I2S(FF_E2E_zpTicks) + ",shared=" + FF_E2E_Bool(GetPlayerAlliance(Player(0), Player(1), ALLIANCE_SHARED_CONTROL)) + ",x=" + FF_E2E_R2S(GetUnitX(FF_E2E_zpHero)) + ",y=" + FF_E2E_R2S(GetUnitY(FF_E2E_zpHero)) + ",shipx=" + FF_E2E_R2S(GetUnitX(FF_E2E_zpShip)) + ",shipy=" + FF_E2E_R2S(GetUnitY(FF_E2E_zpShip)) + ",alive=" + FF_E2E_Bool(FF_UnitAlive(FF_E2E_zpHero)))
endfunction

// Shared control from the client to slot 2, set by script.
function FF_E2E_ZpShare takes boolean on returns nothing
    call SetPlayerAlliance(Player(0), Player(1), ALLIANCE_SHARED_CONTROL, on)
endfunction

// Puts the zeppelin and `hero` side by side on open ground and orders the zeppelin to load the hero.
function FF_E2E_ZpLoad takes unit hero returns nothing
    set FF_E2E_zpHero = hero
    call SetUnitPosition(FF_E2E_zpShip, FF_E2E_ZP_HOME_X, FF_E2E_ZP_HOME_Y)
    call SetUnitPosition(hero, FF_E2E_ZP_HOME_X + 120.0, FF_E2E_ZP_HOME_Y)
    call FF_E2E_Row("load,step=" + FF_E2E_zpStep + ",order=" + FF_E2E_Bool(IssueTargetOrder(FF_E2E_zpShip, "load", hero)))
endfunction

function FF_E2E_ZpWalked takes nothing returns nothing
    call FF_E2E_Row("walk,step=" + FF_E2E_zpStep + ",dx=" + FF_E2E_R2S(GetUnitX(FF_E2E_zpHero) - FF_E2E_zpX))
    call FF_E2E_After(0.5, FF_E2E_zpNext)
endfunction

// Counts tenths of a second until the hero is out (gives up after 5 s), then lets the hero walk.
function FF_E2E_ZpWaitOut takes nothing returns nothing
    if IsUnitLoaded(FF_E2E_zpHero) and FF_E2E_zpTicks < 50 then
        set FF_E2E_zpTicks = FF_E2E_zpTicks + 1
        call FF_E2E_After(0.1, function FF_E2E_ZpWaitOut)
        return
    endif
    call FF_E2E_ZpRow()
    set FF_E2E_zpX = GetUnitX(FF_E2E_zpHero)
    call IssuePointOrder(FF_E2E_zpHero, "move", FF_E2E_zpX + 300.0, GetUnitY(FF_E2E_zpHero))
    call FF_E2E_After(1.5, function FF_E2E_ZpWalked)
endfunction

function FF_E2E_ZpExpectOut takes code next returns nothing
    set FF_E2E_zpNext = next
    set FF_E2E_zpTicks = 0
    call FF_E2E_ZpWaitOut()
endfunction

// --- own hero ---------------------------------------------------------------------------------------------------

function FF_E2E_ZpOwnRead takes nothing returns nothing
    call FF_E2E_ZpRow()
    call FF_E2E_Done()
endfunction

function FF_E2E_ZpOwn takes nothing returns nothing
    set FF_E2E_zpStep = "own"
    set FF_E2E_zpTicks = 0
    call FF_E2E_ZpLoad(udg_herO[1])
    call FF_E2E_After(6.0, function FF_E2E_ZpOwnRead)
endfunction

// --- over a black area ------------------------------------------------------------------------------------------

function FF_E2E_ZpEdgeUnshare takes nothing returns nothing
    call FF_E2E_Row("edge,aboard=" + FF_E2E_Bool(IsUnitLoaded(FF_E2E_zpHero)) + ",order=" + FF_E2E_Bool(IssueTargetOrder(FF_E2E_zpShip, "unload", FF_E2E_zpHero)))
    call FF_E2E_ZpShare(false)
    call FF_E2E_ZpExpectOut(function FF_E2E_ZpOwn)
endfunction

function FF_E2E_ZpEdgeFly takes nothing returns nothing
    call SetUnitX(FF_E2E_zpShip, 0.0)
    call SetUnitY(FF_E2E_zpShip, -2900.0)
    call FF_E2E_After(1.0, function FF_E2E_ZpEdgeUnshare)
endfunction

function FF_E2E_ZpEdge takes nothing returns nothing
    set FF_E2E_zpStep = "edge"
    call FF_E2E_ZpShare(true)
    call FF_E2E_ZpLoad(udg_herO[2])
    call FF_E2E_After(3.0, function FF_E2E_ZpEdgeFly)
endfunction

// --- boarding without shared control ----------------------------------------------------------------------------

function FF_E2E_ZpBoardRead takes nothing returns nothing
    call FF_E2E_ZpExpectOut(function FF_E2E_ZpEdge)
endfunction

// The two ways aboard: the zeppelin loads the hero, or the hero is sent to the zeppelin.
function FF_E2E_ZpBoard takes nothing returns nothing
    set FF_E2E_zpStep = "board"
    call FF_E2E_ZpLoad(udg_herO[2])
    call FF_E2E_Row("send,step=board,order=" + FF_E2E_Bool(IssueTargetOrder(udg_herO[2], "smart", FF_E2E_zpShip)))
    call FF_E2E_After(4.0, function FF_E2E_ZpBoardRead)
endfunction

function FF_E2E_ZpOnBoard takes nothing returns nothing
    call FF_E2E_Row("boarded,step=" + FF_E2E_zpStep + ",slot=" + I2S(GetPlayerId(GetOwningPlayer(GetLoadedUnit())) + 1))
endfunction

// --- unticking Share Units in the Allies menu -------------------------------------------------------------------

// Waits (up to 40 s) for the runner's clicks in the menu to take the shared control away.
function FF_E2E_ZpUnticked takes nothing returns nothing
    if GetPlayerAlliance(Player(0), Player(1), ALLIANCE_SHARED_CONTROL) and FF_E2E_zpTicks < 400 then
        set FF_E2E_zpTicks = FF_E2E_zpTicks + 1
        call FF_E2E_After(0.1, function FF_E2E_ZpUnticked)
        return
    endif
    call FF_E2E_ZpExpectOut(function FF_E2E_ZpBoard)
endfunction

function FF_E2E_ZpUntick takes nothing returns nothing
    call FF_E2E_ZpRow()
    set FF_E2E_zpStep = "untick"
    set FF_E2E_zpTicks = 0
    call BlzFrameClick(BlzGetFrameByName("UpperButtonBarAlliesButton", 0))
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq " + FF_E2E_ZP_UNTICK)
    call FF_E2E_ZpUnticked()
endfunction

function FF_E2E_ZpRide takes nothing returns nothing
    set FF_E2E_zpStep = "ride"
    call FF_E2E_Row("sharing,start=" + FF_E2E_Bool(GetPlayerAlliance(Player(0), Player(1), ALLIANCE_SHARED_CONTROL)))
    call FF_E2E_ZpLoad(udg_herO[2])
    call FF_E2E_After(7.0, function FF_E2E_ZpUntick)
endfunction

// The host's game-type dialog: "Pub Game Default", the first of the main map's four buttons.
function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    local trigger t = CreateTrigger()
    call FF_E2E_Begin("zeppelin")
    call FF_E2E_Active()
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_LOADED)
    call TriggerAddAction(t, function FF_E2E_ZpOnBoard)
    set t = null
    call HeroPick_Register(CreateUnit(Player(0), 'H005', 0.0, -900.0, 0.0), 1)
    call HeroPick_Register(CreateUnit(Player(1), 'H005', 0.0, -900.0, 0.0), 2)
    set FF_E2E_zpShip = CreateUnit(Player(0), 'n00A', FF_E2E_ZP_HOME_X, FF_E2E_ZP_HOME_Y, 0.0)
    // past the game's start, which shares control between all teammates
    call FF_E2E_After(15.0, function FF_E2E_ZpRide)
endfunction
