// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): what the players' shared settings do in the game.
//
//   vote.pool, vote.heroes   the map answers the vote for the player and tells them (FFVote_UseSaved in war3map.j)
//   pool.keep                the gold -pool and F3 leave the player
//   pool.menu                the pool menu opens by itself once the player has a hero and pooling is open
//   key.pool                 the map's texts name the player's own key
//   camera.observer          an observer has the automatic camera (-cam), or moves it themselves (-cam off)
//
// Everything here runs for every player on every computer, with the values that reached all of them.

globals
    // whether the moment for the player's pool menu has passed
    boolean array FF_SE_poolAsked
endglobals

// The vote that stands for a value: its place in `values` ("ask|allow|none": ask 0, allow 1, none 2).
function FF_SE_Choice takes integer option, string value returns integer
    local string values = "|" + FF_SO_values[option] + "|"
    local integer stop = FF_Text_Find(values, "|" + value + "|", 0)
    local integer n = 0
    local integer i = 0
    loop
        exitwhen i >= stop
        if SubString(values, i, i + 1) == "|" then
            set n = n + 1
        endif
        set i = i + 1
    endloop
    return n
endfunction

// The player's vote on pooling as FFVotePoolChoice counts it: 1 no pool, 2 pooling, 0 no saved vote.
function FF_SE_PoolVote takes integer slot returns integer
    local integer choice = FF_SE_Choice(FF_SO_VOTE_POOL, FF_SO_Of(slot, FF_SO_VOTE_POOL))
    if choice == 0 then
        return 0
    endif
    return 3 - choice
endfunction

// Starts the automatic camera of an observer, like their -cam (league/30-observercamera.j).
function FF_SE_AutoCamera takes player p returns nothing
    local integer slot = GetPlayerId(p)
    if not FF_oc_CanObserve(p) then
        return
    endif
    set FF_oc_mode[slot] = 2
    set FF_oc_focus[slot] = FF_oc_NextActivePlayer(0)
    set FF_oc_cycleTick[slot] = FF_oc_tick + 240
    set FF_oc_followed[slot] = null
    call DisplayTextToPlayer(p, 0, 0, "|cff32cd32Spectator camera: AUTO|r - cycling players (60s each). Type -cam N to lock one, -cam off to stop.")
endfunction

// Stops it, like their -cam off; the camera keeps the zoom they chose.
function FF_SE_FreeCamera takes player p returns nothing
    local integer slot = GetPlayerId(p)
    if FF_oc_mode[slot] == 0 then
        return
    endif
    set FF_oc_mode[slot] = 0
    set FF_oc_followed[slot] = null
    call ResetToGameCameraForPlayer(p, 0)
    call zoom_RestoreFromCacheForPlayer(p)
    call DisplayTextToPlayer(p, 0, 0, "|cffff8000Spectator camera: OFF|r - free-look.")
endfunction

// Takes over a shared option of slot `slot` (1-24) that has just reached this game.
function FF_SE_Apply takes integer slot, integer option returns nothing
    if option == FF_SO_CAMERA_OBSERVER then
        if FF_SO_Of(slot, option) == "auto" then
            call FF_SE_AutoCamera(Player(slot - 1))
        else
            call FF_SE_FreeCamera(Player(slot - 1))
        endif
    elseif option == FF_SO_END_SCREEN then
        set FF_ES_leaves[slot] = FF_SO_Of(slot, option) == "off"
    elseif slot > 12 then
        return
    elseif option == FF_SO_POOL_KEEP then
        set udg_pool_threshold[slot] = S2I(FF_SO_Of(slot, option))
    elseif option == FF_SO_KEY_POOL then
        set FFKeyPool[slot] = FF_KN_Label(FF_KN_Code(FF_SO_Of(slot, option)))
    elseif option == FF_SO_VOTE_POOL or option == FF_SO_VOTE_HEROES then
        set FFVotePoolSaved[slot] = FF_SE_PoolVote(slot)
        set FFVoteHeroSaved[slot] = FF_SE_Choice(FF_SO_VOTE_HEROES, FF_SO_Of(slot, FF_SO_VOTE_HEROES))
        call FFVote_UseSaved(slot)
    endif
endfunction

// Whether the player has a teammate who can take gold.
function FF_SE_HasAlly takes integer slot returns boolean
    local integer ally = 1
    loop
        exitwhen ally > 12
        if FFP_TargetOk(slot, ally) then
            return true
        endif
        set ally = ally + 1
    endloop
    return false
endfunction

// Every second: opens the pool menu of each player who wants it, once, when they have a hero and pooling is open. A
// player who switches the option on later gets the menu in the next game.
function FF_SE_Tick takes nothing returns nothing
    local integer slot = 1
    if FF_ES_on or not FFR4_PoolingAllowed() then
        return
    endif
    loop
        exitwhen slot > 12
        if not FF_SE_poolAsked[slot] and udg_herO[slot] != null then
            set FF_SE_poolAsked[slot] = true
            if FF_SO_Of(slot, FF_SO_POOL_MENU) == "on" and FF_SE_HasAlly(slot) then
                call FFP_OpenPoolDialog(ConvertedPlayer(slot), false)
            endif
        endif
        set slot = slot + 1
    endloop
endfunction

function FF_SE_Init takes nothing returns nothing
    call TimerStart(CreateTimer(), 1.00, true, function FF_SE_Tick)
endfunction
