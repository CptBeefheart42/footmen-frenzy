// e2e scenario "leaver_bar" (799X): the Leaver Gold bar (49-leavergold.j) on the real client's screen.
//   1. Slot 2 (a computer teammate of the client, slot 1) is marked as a leaver (FF_LG_testLeaver, what debug mode's
//      -leaver does; debug mode itself is off in a bot-hosted game). The bar waits for pooling to open (`early`: not
//      shown while pooling is locked).
//   2. Once pooling is open slot 2 holds 1000 gold, slots 1 and 3 none; two seconds later the bar's state is recorded
//      (`bar`) and the runner takes a screenshot, clicks Split on the bar just above the minimap and takes another.
//   3. The gold of slots 1-3 afterwards (`gold`): Split moved slot 2's gold to slots 1 and 3, 500 each.

// Where the runner clicks Split: fractions of the 4:3 UI area, from the left and from the top.
function FF_E2E_LbSplitTap takes nothing returns string
    return "0.150 0.732"
endfunction

function FF_E2E_LbGold takes nothing returns nothing
    call FF_E2E_Row("gold,g1=" + I2S(GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)) + ",g2=" + I2S(GetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD)) + ",g3=" + I2S(GetPlayerState(Player(2), PLAYER_STATE_RESOURCE_GOLD)))
    call FF_E2E_Done()
endfunction

function FF_E2E_LbShown takes nothing returns nothing
    call FF_E2E_Row("bar,team=" + I2S(udg_teamnumber[1]) + ",show=" + FF_E2E_Bool(FF_LG_show[1]) + ",created=" + FF_E2E_Bool(FF_LG_bar != null) + ",visible=" + FF_E2E_Bool(FF_LG_bar != null and BlzFrameIsVisible(FF_LG_bar)))
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq shot; tap " + FF_E2E_LbSplitTap() + "; wait 2; shot")
    call FF_E2E_After(10.0, function FF_E2E_LbGold)
endfunction

// Waits for pooling to open, then gives the gold out and looks at the bar two seconds later.
function FF_E2E_LbWaitPool takes nothing returns nothing
    if not FFR4_PoolingAllowed() then
        call FF_E2E_After(1.0, function FF_E2E_LbWaitPool)
        return
    endif
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 0)
    call SetPlayerState(Player(1), PLAYER_STATE_RESOURCE_GOLD, 1000)
    call SetPlayerState(Player(2), PLAYER_STATE_RESOURCE_GOLD, 0)
    call FF_E2E_After(2.5, function FF_E2E_LbShown)
endfunction

function FF_E2E_LbEarly takes nothing returns nothing
    call FF_E2E_Row("early,pool=" + FF_E2E_Bool(FFR4_PoolingAllowed()) + ",show=" + FF_E2E_Bool(FF_LG_show[1]))
    call FF_E2E_LbWaitPool()
endfunction

// The host's game-type dialog: "Pub Game Default", the first of the main map's four buttons.
function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("leaver_bar")
    call FF_E2E_Active()
    // a hero, so the AFK kick (no hero once pooling opens) leaves the client in the game
    call HeroPick_Register(CreateUnit(Player(0), 'H005', -2600.0, -300.0, 0.0), 1)
    set FF_LG_testLeaver[2] = true
    call FF_E2E_After(2.5, function FF_E2E_LbEarly)
endfunction
