// FF e2e test addon, 799X: the vote a bot-hosted game opens instead of the host's game-type dialog. The map skips
// that dialog for a hosting bot (FF_hostBotGame) and asks every human "Allow Pooling?" at 1s (FFVote_Start(3)).

// Where the runner clicks the vote's first button ("Allow Pooling (Default)", fractions of the 4:3 UI area).
function FF_E2E_MapVoteClick takes nothing returns string
    return "0.5 0.542"
endfunction

// Whether the vote is still to come or still open.
function FF_E2E_MapVotePending takes nothing returns boolean
    return FF_HostBotInGame() and (FFVoteKind != 0 or not udg_Host_Picked_A_Game_Mode)
endfunction

// Default host game-type dialog click (Public Game) for dual-map scenarios.
function FF_E2E_DefaultHostClick takes nothing returns string
    return "0.5 0.478"
endfunction
