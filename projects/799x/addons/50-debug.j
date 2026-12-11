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
//   heroes     unlimited hero picks: hero limit 12 and food cap 60 per player (a hero costs 5 food; the map's
//              init gives each player exactly 5), and the tavern's "already picked" flag (udg_tp_kill, set by the
//              map's TP hero trigger) is cleared every 0.25s, so every hero you buy is teleported out and becomes
//              your hero.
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

function FF_DBG_Keep takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= 12
        set udg_tp_kill[i + 1] = false
        call SetPlayerMaxHeroesAllowed(12, Player(i))
        if GetPlayerState(Player(i), PLAYER_STATE_FOOD_CAP_CEILING) < 60 then
            call SetPlayerState(Player(i), PLAYER_STATE_FOOD_CAP_CEILING, 60)
        endif
        if GetPlayerState(Player(i), PLAYER_STATE_RESOURCE_FOOD_CAP) < 60 then
            call SetPlayerState(Player(i), PLAYER_STATE_RESOURCE_FOOD_CAP, 60)
        endif
        set i = i + 1
    endloop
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
    call FF_DBG_Keep()
    call TimerStart(CreateTimer(), 0.25, true, function FF_DBG_Keep)
    call DisplayTimedTextToForce(GetPlayersAll(), 20.0, "|cffffcc00DEBUG MODE|r enabled by vote: everyone can now use |cffffcc00-lvl <level>|r (selected hero), |cffffcc00-gold <amount>|r and pick unlimited heroes.")
    // a modes row already written (the modes are final) is rebuilt with ffdebug=1
    if FF_us_modes != null then
        call FF_us_OnModesFinal()
    endif
endfunction

// Injected by the build runner right after `call FF_Init()` (FF_JASS_MAP_ADDONS).
function FF_MapInit takes nothing returns nothing
    local trigger cmd = CreateTrigger()
    local trigger lvl = CreateTrigger()
    local trigger gold = CreateTrigger()
    local trigger leaver = CreateTrigger()
    local integer i = 0
    call FF_MM_Init()
    call FF_MA_Init()
    call FF_LG_Init()
    loop
        exitwhen i >= 12
        call TriggerRegisterPlayerChatEvent(cmd, Player(i), "-debug", true)
        call TriggerRegisterPlayerChatEvent(lvl, Player(i), "-lvl", false)
        call TriggerRegisterPlayerChatEvent(gold, Player(i), "-gold", false)
        call TriggerRegisterPlayerChatEvent(leaver, Player(i), "-leaver", false)
        set i = i + 1
    endloop
    call TriggerAddAction(cmd, function FF_DBG_Cmd)
    call TriggerAddAction(lvl, function FF_DBG_Lvl)
    call TriggerAddAction(gold, function FF_DBG_Gold)
    call TriggerAddAction(leaver, function FF_DBG_Leaver)
    set cmd = null
    set lvl = null
    set gold = null
    set leaver = null
endfunction
