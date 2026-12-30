// FF e2e test addon — start (last file: it calls the scenario, defined in between).

// Game time 3s: the host's dialog (if any) is answered by now. A vote the map still holds open (799X: the pooling
// vote of a bot-hosted game) keeps its click request in the phase file until it is over: the runner clicks again until
// the row is gone, and the dialog pauses the game, so the scenario starts only after the vote.
function FF_E2E_Start takes nothing returns nothing
    if FF_E2E_MapVotePending() then
        call FF_E2E_After(0.5, function FF_E2E_Start)
        return
    endif
    call FF_E2E_PhaseFile("OK 0")
    call FF_E2E_Scenario()
endfunction

// Whether the client sits in one of the 12 player slots (an observer gets no dialog).
function FF_E2E_ClientPlays takes nothing returns boolean
    return GetPlayerId(GetLocalPlayer()) < 12 and GetPlayerController(GetLocalPlayer()) == MAP_CONTROL_USER
endfunction

// Runs from main() after the map's own init. A map whose initialization trigger runs inside InitCustomTriggers
// (799X) has recorded the players' names (udg_orig_player_name) by then; the names set here replace those records.
function FF_E2E_Init takes nothing returns nothing
    local integer i = 0
    // The client (the one User slot): the e2e build's E2E_BOT name, also on its bot list (stage.py)
    if FF_E2E_ClientName() != "" then
        loop
            exitwhen i >= bj_MAX_PLAYER_SLOTS
            if GetPlayerController(Player(i)) == MAP_CONTROL_USER and GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING then
                call SetPlayerName(Player(i), FF_E2E_ClientName())
            endif
            set i = i + 1
        endloop
        set i = 0
    endif
    // Computer slots get battletag-like names as long as real ones get (clan tag, 6-digit number): the league
    // keys players by battletag, and 12 of these don't fit into one Preload string (roster + roster_more).
    loop
        exitwhen i >= 12
        if GetPlayerController(Player(i)) == MAP_CONTROL_COMPUTER then
            if i < 9 then
                call SetPlayerName(Player(i), "(E2E)LongBattleTag0" + I2S(i + 1) + "#10000" + I2S(i + 1))
            else
                call SetPlayerName(Player(i), "(E2E)LongBattleTag" + I2S(i + 1) + "#1000" + I2S(i + 1))
            endif
        endif
        if udg_orig_player_name[i + 1] != null and udg_orig_player_name[i + 1] != "" then
            set udg_orig_player_name[i + 1] = GetPlayerName(Player(i))
        endif
        set i = i + 1
    endloop
    set i = 0
    set FF_E2E_chatTrig = CreateTrigger()
    loop
        exitwhen i >= bj_MAX_PLAYER_SLOTS
        call TriggerRegisterPlayerChatEvent(FF_E2E_chatTrig, Player(i), "", false)
        set i = i + 1
    endloop
    call TriggerAddAction(FF_E2E_chatTrig, function FF_E2E_OnChat)
    // A hosting bot gets no game-type dialog: the map asks every player in the game its vote instead, wherever the client
    // sits (FF_E2E_MapVoteClick), answered with its first button in every scenario: a dialog click is no activity for
    // the AFK rule. Without a bot the client in slot 1 is the host and answers the game-type dialog (shown at 1s).
    if FF_HostBotInGame() then
        if FF_E2E_ClientPlays() and FF_E2E_MapVoteClick() != "" then
            call FF_E2E_PhaseFile("WAIT 0 click " + FF_E2E_MapVoteClick())
        endif
    elseif GetLocalPlayer() == Player(0) and FF_E2E_ClientPlays() and FF_E2E_HostClick() != "" then
        call FF_E2E_PhaseFile("WAIT 0 click " + FF_E2E_HostClick())
    endif
    // after the addons' own boot (FF_Init: 0.10s) and the map's init
    call FF_E2E_After(3.0, function FF_E2E_Start)
endfunction
