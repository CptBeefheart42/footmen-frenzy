// FF e2e test addon, Solo: a bot-hosted game opens no vote (the map picks its mode itself).

function FF_E2E_MapVoteClick takes nothing returns string
    return ""
endfunction

function FF_E2E_MapVotePending takes nothing returns boolean
    return false
endfunction

// Default host game-type dialog click (Normal Game Standard) for dual-map scenarios.
function FF_E2E_DefaultHostClick takes nothing returns string
    return "0.5 0.542"
endfunction
