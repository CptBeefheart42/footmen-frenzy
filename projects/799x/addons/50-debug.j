// FF addons, main (9v3) map only (FF_JASS_MAP_ADDONS) — a debug switch for testing heroes quickly.
//
//   -debug     a vote, never in a game a hosting bot is in (FF_hostBotGame: the games the EFL bots score). Each
//              player in slots 1-12 votes once, during the first FF_CFG_DEBUG_VOTE_WINDOW_S seconds of the game.
//              FF_CFG_DEBUG_VOTE_PLAYERS votes switch debug mode on; with fewer active human players than that, one
//              vote is enough (test lobbies). Votes are announced without names. Debug mode is on for EVERYONE in
//              this game and marks the game in the result file's modes row (ffdebug=1, 45-modes.j):
//   -lvl N     sets your selected heroes (or, with none selected, your picked hero) to level N (1-100);
//              plain "-lvl" adds one level.
//   -gold N    adds N gold (1-1000000) to you; plain "-gold" adds 10000.
//   -leaver N  marks the player in slot N (1-12) as a leaver for the Leaver Gold bar (49-leavergold.j), or unmarks
//              them; plain "-leaver" does it for your first teammate. Works with computer players, who never leave.
//   -endscreen N  shows the end screen (49e-endshow.j) with a made-up match that team N (1-4) won, or your own team with
//              plain "-endscreen"; the game goes on after a click on "Back to the game", or ends in the real end screen
//              when it is won meanwhile. "city" or "forest" at the end ("-endscreen 1 forest") chooses what surrounds
//              the winners, for the rest of the game.
//   -endgame N ends the game with team N (1-4) as the winner: every player of the other teams gives up, as after
//              "Yep, kill me!" in the map's own -killme, so their bases fall 7 to 20 seconds later. Everything that
//              follows is the real end of a game.
//   unlocked   all techs are open and all shops are full (48-unlock.j).
//   heroes     unlimited hero picks: the picking core's debug rule (HeroPick_ExtraHeroes, docs/hero-picking.md):
//              a player with a hero who buys picks for a teammate who needs one, otherwise gets an extra hero.
// Until someone types -debug nothing changes; the map's own -lvl (admin level 105, unit level) and -debug stay as they are.

globals
    boolean FF_DBG_on = false
    integer FF_DBG_want = 0
    integer FF_DBG_count = 0
    boolean array FF_DBG_voted
    integer FF_DBG_votes = 0
endglobals

// Debug mode is for test lobbies: never in a game a hosting bot is in.
function FF_DBG_Allowed takes nothing returns boolean
    return not FF_hostBotGame
endfunction

function FF_DBG_SetLevel takes unit u returns nothing
    local integer target = FF_DBG_want
    if target <= 0 then
        set target = GetHeroLevel(u) + 1
    endif
    if target > 100 then
        set target = 100
    endif
    if target > GetHeroLevel(u) then
        call SetHeroLevel(u, target, true)
    elseif target < GetHeroLevel(u) then
        call UnitStripHeroLevel(u, GetHeroLevel(u) - target)
    endif
    set FF_DBG_count = FF_DBG_count + 1
endfunction

function FF_DBG_LevelEnum takes nothing returns nothing
    local unit u = GetEnumUnit()
    if IsUnitType(u, UNIT_TYPE_HERO) and GetOwningPlayer(u) == GetTriggerPlayer() and GetWidgetLife(u) > 0.405 then
        call FF_DBG_SetLevel(u)
    endif
    set u = null
endfunction

function FF_DBG_Lvl takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local string msg = GetEventPlayerChatString()
    local unit hero = udg_herO[GetPlayerId(p) + 1]
    local group g
    if not FF_DBG_on or SubString(msg, 0, 4) != "-lvl" then
        return
    endif
    set FF_DBG_want = 0
    if StringLength(msg) > 5 then
        set FF_DBG_want = S2I(SubString(msg, 5, StringLength(msg)))
    endif
    set FF_DBG_count = 0
    set g = GetUnitsSelectedAll(p)
    call ForGroup(g, function FF_DBG_LevelEnum)
    call DestroyGroup(g)
    if FF_DBG_count == 0 and hero != null and GetWidgetLife(hero) > 0.405 then
        call FF_DBG_SetLevel(hero)
    endif
    if FF_DBG_count == 0 then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-lvl: select your hero first (or pick one).")
    endif
    set g = null
    set hero = null
endfunction

function FF_DBG_Gold takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local string msg = GetEventPlayerChatString()
    local integer amount = 10000
    if not FF_DBG_on or SubString(msg, 0, 5) != "-gold" then
        return
    endif
    if StringLength(msg) > 6 then
        set amount = S2I(SubString(msg, 6, StringLength(msg)))
    endif
    if amount < 1 or amount > 1000000 then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-gold: use an amount from 1 to 1000000, e.g. -gold 50000")
        return
    endif
    call SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + amount)
endfunction

// The slot `-leaver` acts on: the number typed after it, or the first other active slot of `pn`'s team; 0 if none.
function FF_DBG_LeaverSlot takes integer pn, string msg returns integer
    local integer i = 1
    if StringLength(msg) > 8 then
        return S2I(SubString(msg, 8, StringLength(msg)))
    endif
    loop
        exitwhen i > 12
        if i != pn and udg_player_active[i] and udg_teamnumber[i] == udg_teamnumber[pn] then
            return i
        endif
        set i = i + 1
    endloop
    return 0
endfunction

function FF_DBG_Leaver takes nothing returns nothing
    local player p = GetTriggerPlayer()
    local string msg = GetEventPlayerChatString()
    local integer slot
    if not FF_DBG_on or SubString(msg, 0, 7) != "-leaver" then
        return
    endif
    set slot = FF_DBG_LeaverSlot(GetPlayerId(p) + 1, msg)
    if slot < 1 or slot > 12 or not udg_player_active[slot] then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-leaver: use the slot of an active player (1-12), e.g. -leaver 2")
        return
    endif
    set FF_LG_testLeaver[slot] = not FF_LG_testLeaver[slot]
    if FF_LG_testLeaver[slot] then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-leaver: slot " + I2S(slot) + " counts as a leaver for the Leaver Gold bar.")
    else
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-leaver: slot " + I2S(slot) + " no longer counts as a leaver.")
    endif
endfunction

// Shows the end screen for the team in the message, or for the player's own.
function FF_DBG_EndScreen takes nothing returns nothing
    local string said = GetEventPlayerChatString()
    local integer team = S2I(SubString(said, 11, 12))
    local integer scene = 13
    if not FF_DBG_on then
        return
    endif
    if team < 1 or team > 4 then
        set team = GetPlayerId(GetTriggerPlayer()) / 3 + 1
        set scene = 11
    endif
    call FF_WN_ChooseScene(SubString(said, scene, StringLength(said)))
    call FF_ES_Try(team)
endfunction

// Whether a player of `team` is still in the game.
function FF_DBG_TeamPlays takes integer team returns boolean
    return not END_TeamAllInactive(team)
endfunction

// Makes every player who is not in `team` give up, like the "yes" button of the map's -killme (Trig_suicide_pressed).
// Returns whether there was anybody.
function FF_DBG_KillOthers takes integer team returns boolean
    local integer slot = 1
    local boolean any = false
    loop
        exitwhen slot > 12
        if udg_player_active[slot] and (slot - 1) / 3 + 1 != team then
            set any = true
            if not udg_Suicide_Has_Started[slot] then
                set udg_Suicide_Has_Started[slot] = true
                set udg_temp_playernumber = slot
                call TriggerExecute(gg_trg_suicide_after_10_seconds)
            endif
        endif
        set slot = slot + 1
    endloop
    return any
endfunction

// Ends the game with the team in the message as the winner. A tester alone in the game has nobody to beat: then the map
// checks for a winner at once.
function FF_DBG_EndGame takes nothing returns nothing
    local integer team = S2I(SubString(GetEventPlayerChatString(), 9, 10))
    if not FF_DBG_on then
        return
    endif
    if team < 1 or team > 4 or not FF_DBG_TeamPlays(team) then
        call DisplayTimedTextToPlayer(GetTriggerPlayer(), 0, 0, 5.0, "-endgame: use a team that is still in the game (1-4), e.g. -endgame 1")
        return
    endif
    if not FF_DBG_KillOthers(team) then
        call ConditionalTriggerExecute(gg_trg_END)
    endif
endfunction

// Votes needed: FF_CFG_DEBUG_VOTE_PLAYERS, or one when fewer active human players are in the game.
function FF_DBG_VotesNeeded takes nothing returns integer
    local integer humans = 0
    local integer i = 1
    loop
        exitwhen i > 12
        if FFMode_IsActiveHuman(ConvertedPlayer(i)) then
            set humans = humans + 1
        endif
        set i = i + 1
    endloop
    if humans < FF_CFG_DEBUG_VOTE_PLAYERS then
        return 1
    endif
    return FF_CFG_DEBUG_VOTE_PLAYERS
endfunction

// Counts the vote of `p` and tells everyone the tally without names. Returns true once enough players voted.
function FF_DBG_Vote takes player p returns boolean
    local integer slot = GetPlayerId(p) + 1
    local integer needed = FF_DBG_VotesNeeded()
    if TimerGetElapsed(FF_gameTimer) > FF_CFG_DEBUG_VOTE_WINDOW_S then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-debug: voting is only open during the first " + I2S(FF_CFG_DEBUG_VOTE_WINDOW_S) + " seconds of the game.")
        return false
    endif
    if FF_DBG_voted[slot] then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-debug: you already voted.")
        return false
    endif
    set FF_DBG_voted[slot] = true
    set FF_DBG_votes = FF_DBG_votes + 1
    if FF_DBG_votes >= needed then
        return true
    endif
    call DisplayTimedTextToForce(GetPlayersAll(), 10.0, "|cffffcc00Debug mode vote:|r " + I2S(FF_DBG_votes) + "/" + I2S(needed) + " (type |cffffcc00-debug|r within the first " + I2S(FF_CFG_DEBUG_VOTE_WINDOW_S) + " seconds to vote).")
    return false
endfunction

function FF_DBG_Cmd takes nothing returns nothing
    local player p = GetTriggerPlayer()
    if not FF_DBG_Allowed() then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "-debug: not in games hosted by the EFL bots.")
        return
    endif
    if FF_DBG_on then
        call DisplayTimedTextToPlayer(p, 0, 0, 5.0, "Debug mode is already on.")
        return
    endif
    if not FF_DBG_Vote(p) then
        return
    endif
    set FF_DBG_on = true
    set HeroPick_ExtraHeroes = true
    call FF_UL_All()
    call ExecuteFunc("FF_Settings_OpenKeys")
    call DisplayTimedTextToForce(GetPlayersAll(), 20.0, "|cffffcc00DEBUG MODE|r enabled by vote: everyone can now use |cffffcc00-lvl <level>|r (selected hero), |cffffcc00-gold <amount>|r and pick unlimited heroes. All techs are open and all shops are full. |cffffcc00F9|r has a page |cffffcc00Hotkeys|r, |cffffcc00F8|r has every skin.")
    call DisplayTimedTextToForce(GetPlayersAll(), 20.0, "|cffffcc00-endscreen <team>|r shows the end screen with a made-up match (add |cffffcc00city|r or |cffffcc00forest|r for its surroundings), |cffffcc00-endgame <team>|r makes that team win.")
    // a modes row already written (the modes are final) is rebuilt with ffdebug=1
    if FF_us_modes != null then
        call FF_us_OnModesFinal()
    endif
endfunction

// Listens for the debug commands.
function FF_DBG_Init takes nothing returns nothing
    local trigger cmd = CreateTrigger()
    local trigger lvl = CreateTrigger()
    local trigger gold = CreateTrigger()
    local trigger leaver = CreateTrigger()
    local trigger endscreen = CreateTrigger()
    local trigger endgame = CreateTrigger()
    local integer i = 0
    loop
        exitwhen i >= 12
        call TriggerRegisterPlayerChatEvent(cmd, Player(i), "-debug", true)
        call TriggerRegisterPlayerChatEvent(lvl, Player(i), "-lvl", false)
        call TriggerRegisterPlayerChatEvent(gold, Player(i), "-gold", false)
        call TriggerRegisterPlayerChatEvent(leaver, Player(i), "-leaver", false)
        call TriggerRegisterPlayerChatEvent(endscreen, Player(i), "-endscreen", false)
        call TriggerRegisterPlayerChatEvent(endgame, Player(i), "-endgame", false)
        set i = i + 1
    endloop
    call TriggerAddAction(cmd, function FF_DBG_Cmd)
    call TriggerAddAction(lvl, function FF_DBG_Lvl)
    call TriggerAddAction(gold, function FF_DBG_Gold)
    call TriggerAddAction(leaver, function FF_DBG_Leaver)
    call TriggerAddAction(endscreen, function FF_DBG_EndScreen)
    call TriggerAddAction(endgame, function FF_DBG_EndGame)
    set cmd = null
    set lvl = null
    set gold = null
    set leaver = null
    set endscreen = null
    set endgame = null
endfunction
