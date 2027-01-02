// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the end screen.
//
// When the winner is declared (END_DeclareWinner, hooked in anchors.txt) the war stops and a show of five pages begins:
// the winners on their hill of gold (49c-winners.j), then the match, the teams, the stats and the awards (49d-endpages.j).
// Everybody turns their own pages, with the tabs, the arrows or the mouse wheel on the strip at the top, or with the left
// and right arrow keys and Tab, and the show stays until the player ends the game. The game of a player who chose "Leave
// after 10 seconds" in the settings ends by itself. The map's victory and defeat windows, which end the game 20 seconds
// after the win, come up only for the league's bots, which leave by themselves (anchors.txt). project.json switches the
// show off ("end_screen", "on"); then everybody gets those windows.
//
// Two more scenes belong to the pages: on "Teams" every player sees their own base rise from the ground again with their
// hero in front of it (a watcher sees any player's), and on "Awards" the heroes stand on their cards in a black sky, high
// above the battlefield.
//
// In debug mode (50-debug.j) "-endscreen [team]" shows everything with a made-up match in the running game, and gives the
// game back when somebody clicks "Back to the game".
//
// Which page a player is on is the same on every computer. A computer draws only its own player's page.

globals
    constant real FF_ES_STEP = 0.03
    constant integer FF_ES_WATCHERS = 24
    // the bases' depth before they rise, how far the hero stands before the base, and the camera behind the hero
    constant real FF_ES_DEPTH = 520.0
    constant real FF_ES_BEFORE = 420.0
    constant real FF_ES_AWAY = 620.0
    // the awards' stage: above the middle of the battlefield, where the ground is flat, the heroes side by side
    constant real FF_ES_SKY = 2500.0
    constant real FF_ES_SKY_X = 0.0
    constant real FF_ES_SKY_Y = -256.0
    constant real FF_ES_SKY_GAP = 130.0
    constant real FF_ES_SKY_AWAY = 1144.0
    // the heroes' size there; those with a larger selection circle than this are shown smaller, so that they fit
    constant real FF_ES_SKY_SIZE = 0.72
    constant real FF_ES_SKY_WIDE = 1.7
    // "End game" works from this step on (6 seconds): people still click units when the show begins
    constant integer FF_ES_LOCK = 200
    // and from this one on (10 seconds) the game ends for those who do not want to stay
    constant integer FF_ES_ENOUGH = 333
    boolean FF_ES_on = false
    // whether the running game goes on afterwards (debug mode), or the game is won and stays open (read by anchors.txt)
    boolean FF_ES_goesOn = false
    boolean FF_ES_stays = false
    // who does not want to stay, by slot (1-24): the option "When the game ends" (51d-settings-effects.j)
    boolean array FF_ES_leaves
    // the game was won behind a show of debug mode: that show makes way for the real one
    boolean FF_ES_won = false
    // who destroyed the last base (set by anchors.txt: the map declares the winner before the match log hears of it)
    player FF_ES_striker = null
    timer FF_ES_timer = null
    timer FF_ES_wait = null
    integer FF_ES_ticks = 0
    integer FF_ES_built = 0
    boolean FF_ES_ready = false
    boolean FF_ES_closing = false
    // every player's page (0: nobody there) and how long it is open
    integer array FF_ES_page
    real array FF_ES_clock
    // the page this computer shows
    integer FF_ES_drawn = 0
    // whose base every player sees on "Teams": their own, a watcher any
    integer array FF_ES_shown
    // every slot's base: where it stood, its model, the light over it, and how long it has been rising (-1: not yet)
    real array FF_ES_homeX
    real array FF_ES_homeY
    effect array FF_ES_home
    effect array FF_ES_light
    unit array FF_ES_homeHero
    real array FF_ES_rising
    unit array FF_ES_star
endglobals

// 0 before the start, 1 after `length` seconds, and quick at first, slow at the end in between.
function FF_ES_Ease takes real clock, real length returns real
    local real t = RMaxBJ(0.0, RMinBJ(1.0, clock / length))
    return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)
endfunction

function FF_ES_Black takes boolean black, real seconds returns nothing
    if black then
        call CinematicFadeBJ(bj_CINEFADETYPE_FADEOUT, seconds, "ReplaceableTextures\\CameraMasks\\Black_mask.blp", 0.0, 0.0, 0.0, 0.0)
    else
        call CinematicFadeBJ(bj_CINEFADETYPE_FADEIN, seconds, "ReplaceableTextures\\CameraMasks\\Black_mask.blp", 0.0, 0.0, 0.0, 0.0)
    endif
endfunction

//===========================================================================
// The own base
//===========================================================================
// The direction from the middle of the map to a slot's base, in radians.
function FF_ES_HomeAngle takes integer slot returns real
    return Atan2(FF_ES_homeY[slot] + 256.0, FF_ES_homeX[slot])
endfunction

// Puts the model of every player's base under the ground and their hero in front of it. A base that still stands makes
// room for its model.
function FF_ES_MakeHome takes integer slot returns nothing
    local real a
    local integer troop = FF_EV_troop[slot]
    set FF_ES_rising[slot] = -1.0
    set FF_ES_homeX[slot] = GetStartLocationX(GetPlayerStartLocation(Player(slot - 1)))
    set FF_ES_homeY[slot] = GetStartLocationY(GetPlayerStartLocation(Player(slot - 1)))
    set FF_ES_home[slot] = null
    set FF_ES_homeHero[slot] = null
    if not FF_EV_here[slot] then
        return
    endif
    set a = FF_ES_HomeAngle(slot)
    if FF_UnitAlive(udg_base[slot]) and not IsUnitHidden(udg_base[slot]) then
        call ShowUnit(udg_base[slot], false)
        call GroupAddUnit(FF_WN_hidden, udg_base[slot])
    endif
    set FF_ES_home[slot] = AddSpecialEffect(FF_ML_model[troop], FF_ES_homeX[slot], FF_ES_homeY[slot])
    call BlzSetSpecialEffectColorByPlayer(FF_ES_home[slot], Player(slot - 1))
    call BlzSetSpecialEffectScale(FF_ES_home[slot], FF_ML_modelScale[troop])
    call BlzSetSpecialEffectYaw(FF_ES_home[slot], 270.0 * bj_DEGTORAD)
    call BlzSetSpecialEffectZ(FF_ES_home[slot], -FF_ES_DEPTH)
    if FF_EV_heroId[slot] != 0 then
        set FF_ES_homeHero[slot] = FF_WN_Actor(slot, FF_EV_heroId[slot], FF_ES_homeX[slot] - FF_ES_BEFORE * Cos(a), FF_ES_homeY[slot] - FF_ES_BEFORE * Sin(a), 0.0)
        call BlzSetUnitFacingEx(FF_ES_homeHero[slot], a * bj_RADTODEG + 180.0)
    endif
endfunction

// The own base begins to rise when its player comes to the page for the first time.
function FF_ES_Rise takes integer slot returns nothing
    if FF_ES_home[slot] != null and FF_ES_rising[slot] < 0.0 then
        set FF_ES_rising[slot] = 0.0
        set FF_ES_light[slot] = AddSpecialEffect("Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl", FF_ES_homeX[slot], FF_ES_homeY[slot])
    endif
endfunction

// Lifts the bases that are on their way up; the hero cheers when the base stands.
function FF_ES_RunHomes takes nothing returns nothing
    local integer slot = 1
    local real before
    loop
        exitwhen slot > 12
        set before = FF_ES_rising[slot]
        if FF_ES_home[slot] != null and before >= 0.0 and before < 4.0 then
            set FF_ES_rising[slot] = before + FF_ES_STEP
            call BlzSetSpecialEffectZ(FF_ES_home[slot], (FF_ES_Ease(before - 0.3, 1.6) - 1.0) * FF_ES_DEPTH)
            if before < 1.8 and FF_ES_rising[slot] >= 1.8 and FF_ES_homeHero[slot] != null then
                call SetUnitAnimation(FF_ES_homeHero[slot], "stand victory")
                call QueueUnitAnimation(FF_ES_homeHero[slot], "stand")
            endif
            if FF_ES_rising[slot] >= 3.4 and FF_ES_light[slot] != null then
                call FF_WN_Remove(FF_ES_light[slot])
                set FF_ES_light[slot] = null
            endif
        endif
        set slot = slot + 1
    endloop
endfunction

//===========================================================================
// The awards' stage
//===========================================================================
// Puts the awards' heroes into the sky, each on the ledge of their card.
function FF_ES_MakeStars takes nothing returns nothing
    local integer i = 0
    local real y
    local real high
    loop
        exitwhen i >= FF_EP_awards
        // seen from the camera, 242 points of the screen are one gap here
        set y = FF_ES_SKY_Y - (FF_EP_cardX[i] + FF_EP_CARD_HERO / 2.0 - 960.0) * FF_ES_SKY_GAP / 242.0
        set high = FF_ES_SKY + (540.0 - FF_EP_cardY[i] - FF_EP_CARD_H + 18.0) * FF_ES_SKY_GAP / 242.0
        set FF_ES_star[i] = null
        if FF_EV_heroId[FF_EP_awardSlot[i]] != 0 then
            set FF_ES_star[i] = FF_WN_Actor(FF_EP_awardSlot[i], FF_EV_heroId[FF_EP_awardSlot[i]], FF_ES_SKY_X, y, high)
            call FF_WN_Resize(FF_ES_star[i], FF_ES_SKY_SIZE * FF_ES_SKY_WIDE / RMaxBJ(FF_ES_SKY_WIDE, BlzGetUnitRealField(FF_ES_star[i], UNIT_RF_SELECTION_SCALE)))
        endif
        set i = i + 1
    endloop
endfunction

function FF_ES_CheerStars takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_EP_awards
        if FF_ES_star[i] != null then
            call SetUnitAnimation(FF_ES_star[i], "stand victory")
            call QueueUnitAnimation(FF_ES_star[i], "stand")
        endif
        set i = i + 1
    endloop
endfunction

//===========================================================================
// What this computer shows
//===========================================================================
function FF_ES_Look takes real x, real y, real high, real away, real angle, real turn, real width, real far returns nothing
    call SetCameraField(CAMERA_FIELD_ZOFFSET, high, 0.0)
    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, away, 0.0)
    call SetCameraField(CAMERA_FIELD_ANGLE_OF_ATTACK, angle, 0.0)
    call SetCameraField(CAMERA_FIELD_ROTATION, turn, 0.0)
    call SetCameraField(CAMERA_FIELD_FIELD_OF_VIEW, width, 0.0)
    call SetCameraField(CAMERA_FIELD_FARZ, far, 0.0)
    call PanCameraToTimed(x, y, 0.0)
endfunction

// The camera of "Teams": hero and base stand on one line from it, and it looks 12 degrees to the right of them, because
// the tables cover the right side. It comes a little closer while the base rises.
function FF_ES_LookHome takes integer slot, real clock returns nothing
    local real a = FF_ES_HomeAngle(slot)
    local real look = a - 12.0 * bj_DEGTORAD
    local real away = FF_ES_AWAY + 120.0 * (1.0 - FF_ES_Ease(clock, 3.0))
    local real x = FF_ES_homeX[slot] - FF_ES_BEFORE * Cos(a) - away * Cos(a) + away * Cos(look)
    local real y = FF_ES_homeY[slot] - FF_ES_BEFORE * Sin(a) - away * Sin(a) + away * Sin(look)
    call FF_ES_Look(x, y, 70.0, away, 352.0, look * bj_RADTODEG, 45.0, 9000.0)
endfunction

// "Awards" looks at the stage in the sky. So do the pages without a scene, turned away from the heroes: there is nothing
// to draw behind their panels.
function FF_ES_LookSky takes boolean away returns nothing
    if away then
        call FF_ES_Look(FF_ES_SKY_X, FF_ES_SKY_Y, FF_ES_SKY, FF_ES_SKY_AWAY, 0.0, 180.0, 45.0, 600.0)
    else
        call FF_ES_Look(FF_ES_SKY_X, FF_ES_SKY_Y, FF_ES_SKY, FF_ES_SKY_AWAY, 0.0, 0.0, 45.0, 2200.0)
    endif
endfunction

// Draws the page of this computer's player.
function FF_ES_Draw takes integer page, real clock returns nothing
    if page != FF_ES_drawn then
        set FF_ES_drawn = page
        set FF_WN_watching = page == 1
        call FF_EP_Show(page)
    endif
    if page == 2 then
        call FF_EP_DrawMatch()
        call FF_ES_LookSky(true)
    elseif page == 3 then
        call FF_ES_LookHome(FF_EP_me, clock)
    elseif page == 4 then
        call FF_ES_LookSky(true)
    elseif page == 5 then
        call FF_ES_LookSky(false)
    endif
endfunction

//===========================================================================
// The show
//===========================================================================
// The slot whose base a player sees at first: their own, or the first winner's like FF_EP_FindMe.
function FF_ES_SlotOf takes integer watcher returns integer
    local integer slot = watcher + 1
    if slot <= 12 and FF_EV_here[slot] then
        return slot
    endif
    set slot = FF_EV_team[0] * 3 - 2
    loop
        exitwhen FF_EV_here[slot] or slot >= FF_EV_team[0] * 3
        set slot = slot + 1
    endloop
    return slot
endfunction

// Turns a player to a page, if there is one.
function FF_ES_Turn takes integer watcher, integer page returns nothing
    if page < FF_EP_first or page > FF_EP_PAGES or page == FF_ES_page[watcher] then
        return
    endif
    set FF_ES_page[watcher] = page
    set FF_ES_clock[watcher] = 0.0
    if page == 3 then
        call FF_ES_Rise(FF_ES_shown[watcher])
    endif
endfunction

// Names the button that ends the game, dim as long as it does not work.
function FF_ES_NameLeave takes nothing returns nothing
    if FF_ES_ticks < FF_ES_LOCK then
        call FF_FR_Write(FF_EP_leaveName, FF_FR_OFF, "End game")
    else
        call FF_FR_Write(FF_EP_leaveName, FF_FR_WHITE, "End game")
    endif
endfunction

// Lets go of every watcher's camera that follows a hero (-cam, league/30-observercamera.j).
function FF_ES_FreeCameras takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_ES_WATCHERS
        if FF_oc_mode[i] != 0 then
            set FF_oc_mode[i] = 0
            set FF_oc_followed[i] = null
            call ResetToGameCameraForPlayer(Player(i), 0.0)
        endif
        set i = i + 1
    endloop
endfunction

// A player is done: their game ends with the result they have, and the score screen comes up.
function FF_ES_Leave takes player p returns nothing
    local integer slot = GetPlayerId(p) + 1
    local boolean won = slot <= 12 and FF_EV_here[slot] and FF_EV_place[(slot - 1) / 3 + 1] == 1
    set FF_ES_page[slot - 1] = 0
    if won then
        call RemovePlayer(p, PLAYER_GAME_RESULT_VICTORY)
    else
        call RemovePlayer(p, PLAYER_GAME_RESULT_DEFEAT)
    endif
    if GetLocalPlayer() == p then
        call EndGame(true)
    endif
endfunction

// Ends the game of everybody who does not want to stay.
function FF_ES_SendOut takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_ES_WATCHERS
        if FF_ES_leaves[i + 1] and FF_ES_page[i] > 0 and FF_IsPerson(Player(i)) then
            call FF_ES_Leave(Player(i))
        endif
        set i = i + 1
    endloop
endfunction

function FF_ES_CloseQuestion takes integer slot, dialog question returns nothing
    if question != null then
        call DialogDisplay(Player(slot - 1), question, false)
    endif
endfunction

// Takes the map's questions off everybody's screen; they would stand in front of the pages.
function FF_ES_CloseQuestions takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        call FF_ES_CloseQuestion(slot, FFStartDialog)
        call FF_ES_CloseQuestion(slot, FFVoteDlg[slot])
        call FF_ES_CloseQuestion(slot, Tavern_AllyDialog[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_mode[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_pool[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_pool_th[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_swap[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_downgrade[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_forfeit[slot])
        call FF_ES_CloseQuestion(slot, udg_dlg_votekick[slot])
        call FF_ES_CloseQuestion(slot, udg_Votekick_Dialog_Initiate)
        call FF_ES_CloseQuestion(slot, udg_Votekick_Dialog_YesNo)
        set slot = slot + 1
    endloop
endfunction

// Runs the show: makes the pages while the winners' scene is on, and draws.
function FF_ES_Tick takes nothing returns nothing
    local integer i = 0
    local integer me = GetPlayerId(GetLocalPlayer())
    set FF_ES_ticks = FF_ES_ticks + 1
    if not FF_ES_ready then
        set FF_ES_ready = FF_EP_Build(FF_ES_built)
        set FF_ES_built = FF_ES_built + 1
        if FF_ES_built == 1 then
            call FF_WN_MakeWords(FF_EP_page[1], FF_EV_winner + " wins")
            call BlzFrameSetVisible(FF_EP_page[1], true)
        endif
        if FF_ES_ready then
            call FF_ES_NameLeave()
            set FF_ES_drawn = 0
        endif
    elseif FF_ES_ticks == FF_ES_LOCK then
        call FF_ES_NameLeave()
    endif
    // the hero keys and the group keys still select units
    call ClearSelection()
    call FF_ES_RunHomes()
    if ModuloInteger(FF_ES_ticks, 200) == 60 then
        call FF_ES_CheerStars()
    endif
    if ModuloInteger(FF_ES_ticks, 33) == 0 then
        call FF_WN_Interface(true)
        call FF_WN_ClearMap()
        call FF_ES_FreeCameras()
        call FF_ES_CloseQuestions()
    endif
    if FF_ES_ticks == FF_ES_ENOUGH and not FF_ES_goesOn then
        call FF_ES_SendOut()
    endif
    loop
        exitwhen i >= FF_ES_WATCHERS
        if FF_ES_page[i] > 0 then
            set FF_ES_clock[i] = FF_ES_clock[i] + FF_ES_STEP
        endif
        set i = i + 1
    endloop
    if FF_ES_ready then
        call FF_ES_Draw(FF_ES_page[me], FF_ES_clock[me])
        if FF_ES_won then
            call ExecuteFunc("FF_ES_Close")
        endif
    endif
endfunction

// Behind the black screen: builds the scenes and starts the show. A game nobody had a hero in begins with the match.
function FF_ES_Open takes nothing returns nothing
    local integer i = 1
    set FF_EP_first = 1
    if FF_WN_count > 0 then
        call FF_WN_Open()
    else
        set FF_EP_first = 2
    endif
    call FF_EP_GiveAwards()
    call FF_ES_MakeStars()
    loop
        exitwhen i > 12
        call FF_ES_MakeHome(i)
        set i = i + 1
    endloop
    call FF_WN_ClearMap()
    set i = 0
    loop
        exitwhen i >= FF_ES_WATCHERS
        set FF_ES_page[i] = FF_EP_first
        set FF_ES_shown[i] = FF_ES_SlotOf(i)
        set FF_ES_clock[i] = 0.0
        set i = i + 1
    endloop
    set FF_ES_ticks = 0
    set FF_ES_built = 0
    set FF_ES_ready = false
    set FF_ES_drawn = 0
    call FF_ES_Black(false, 0.6)
    call TimerStart(FF_ES_timer, FF_ES_STEP, true, function FF_ES_Tick)
endfunction

// The screen is black: takes the game's own interface away and lets the beaten heroes fall.
function FF_ES_Set takes nothing returns nothing
    call FF_ES_FreeCameras()
    call FF_ES_CloseQuestions()
    call FF_WN_Enter()
    set FF_WN_watching = FF_WN_count > 0
    if FF_WN_count > 0 then
        call FF_WN_Fell()
    endif
    call TimerStart(FF_ES_wait, FF_WN_FALL, false, function FF_ES_Open)
endfunction

// Begins the show for the view that was filled (49b-endview.j) and the winners gathered with FF_WN_AddTeam.
function FF_ES_Start takes boolean goesOn returns nothing
    set FF_ES_on = true
    set FF_ES_goesOn = goesOn
    set FF_ES_stays = not goesOn
    call FF_ES_Black(true, 0.4)
    call TimerStart(FF_ES_wait, 0.45, false, function FF_ES_Set)
endfunction

// Takes the scenes away piece by piece behind the black screen, then gives the running game back.
function FF_ES_Clear takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        if FF_ES_home[slot] != null then
            call FF_WN_Remove(FF_ES_home[slot])
            set FF_ES_home[slot] = null
            if FF_ES_light[slot] != null then
                call FF_WN_Remove(FF_ES_light[slot])
                set FF_ES_light[slot] = null
            endif
            return
        endif
        set slot = slot + 1
    endloop
    if FF_WN_TakeAway() then
        call PauseTimer(FF_ES_wait)
        call FF_WN_GiveBack()
        call FF_ES_Black(false, 0.4)
        set FF_ES_closing = false
        set FF_ES_on = false
        if FF_ES_won then
            set FF_ES_won = false
            call ExecuteFunc("FF_ES_OnGameEnd")
        endif
    endif
endfunction

function FF_ES_Dark takes nothing returns nothing
    call TimerStart(FF_ES_wait, FF_ES_STEP, true, function FF_ES_Clear)
endfunction

// Ends the show in a game that goes on (debug mode).
function FF_ES_Close takes nothing returns nothing
    if FF_ES_closing or not FF_ES_goesOn then
        return
    endif
    set FF_ES_closing = true
    call PauseTimer(FF_ES_timer)
    call FF_WN_Stop()
    call FF_EP_Hide()
    call FF_ES_Black(true, 0.2)
    call TimerStart(FF_ES_wait, 0.5, false, function FF_ES_Dark)
endfunction

// Whether a player's clicks and keys count: the pages are there, and the player still watches.
function FF_ES_Listens takes integer who returns boolean
    return FF_ES_on and FF_ES_ready and not FF_ES_closing and FF_ES_page[who] > 0
endfunction

// The page a click on the strip leads to from the open one; 0 when it was a click on something else.
function FF_ES_PageOf takes framehandle clicked, integer open returns integer
    local integer i = 1
    if clicked == FF_EP_back then
        return open - 1
    elseif clicked == FF_EP_next then
        return open + 1
    endif
    loop
        exitwhen i > FF_EP_PAGES
        if clicked == FF_EP_tab[i] then
            return i
        endif
        set i = i + 1
    endloop
    return 0
endfunction

// Shows a watcher the next or the previous player (`step` 1 or -1) and their base, from the first winner to the last of the
// beaten.
function FF_ES_Browse takes player p, integer step returns nothing
    local integer who = GetPlayerId(p)
    local integer n = 0
    if who < 12 and FF_EV_here[who + 1] then
        return
    endif
    loop
        exitwhen n >= FF_EP_bands or FF_EP_band[n] == FF_ES_shown[who]
        set n = n + 1
    endloop
    set FF_ES_shown[who] = FF_EP_band[ModuloInteger(n + step, FF_EP_bands)]
    set FF_ES_clock[who] = 0.0
    call FF_ES_Rise(FF_ES_shown[who])
    if GetLocalPlayer() == p then
        set FF_EP_me = FF_ES_shown[who]
        call FF_EP_ShowYou()
    endif
endfunction

// A click on a player in the table. It changes only what the clicking player's computer shows.
function FF_ES_ClickRow takes framehandle clicked returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_EP_rows
        if clicked == FF_EP_rowButton[i] then
            call FF_EP_ShowWho(FF_EP_rowSlot[i])
        endif
        set i = i + 1
    endloop
endfunction

function FF_ES_OnClick takes nothing returns nothing
    local framehandle clicked = BlzGetTriggerFrame()
    local player p = GetTriggerPlayer()
    local integer who = GetPlayerId(p)
    local integer page = FF_ES_PageOf(clicked, FF_ES_page[who])
    // the click must not leave the keyboard with the button
    if GetLocalPlayer() == p then
        call BlzFrameSetEnable(clicked, false)
        call BlzFrameSetEnable(clicked, true)
    endif
    if FF_ES_Listens(who) then
        if page != 0 then
            call FF_ES_Turn(who, page)
        elseif FF_ES_goesOn and clicked == FF_EP_resume then
            call FF_ES_Close()
        elseif clicked == FF_EP_leave then
            if FF_ES_ticks >= FF_ES_LOCK then
                call FF_ES_Leave(p)
            endif
        elseif clicked == FF_EP_before then
            call FF_ES_Browse(p, -1)
        elseif clicked == FF_EP_after then
            call FF_ES_Browse(p, 1)
        elseif GetLocalPlayer() == p then
            call FF_ES_ClickRow(clicked)
        endif
    endif
    set clicked = null
    set p = null
endfunction

// The mouse wheel over the strip turns the pages, one at a time: a swipe sends many events.
function FF_ES_OnWheel takes nothing returns nothing
    local integer who = GetPlayerId(GetTriggerPlayer())
    if not FF_ES_Listens(who) or FF_ES_clock[who] < 0.3 then
        return
    elseif BlzGetTriggerFrameValue() > 0.0 then
        call FF_ES_Turn(who, FF_ES_page[who] - 1)
    else
        call FF_ES_Turn(who, FF_ES_page[who] + 1)
    endif
endfunction

// The left arrow key turns to the previous page, the right one and Tab to the next. No key ends the game: people press
// anything when a game is over.
function FF_ES_OnKey takes nothing returns nothing
    local integer who = GetPlayerId(GetTriggerPlayer())
    if not FF_ES_Listens(who) then
        return
    elseif BlzGetTriggerPlayerKey() == OSKEY_LEFT then
        call FF_ES_Turn(who, FF_ES_page[who] - 1)
    else
        call FF_ES_Turn(who, FF_ES_page[who] + 1)
    endif
endfunction

// The game is won: called by name from END_DeclareWinner (anchors.txt).
function FF_ES_OnGameEnd takes nothing returns nothing
    local integer team = 1
    local integer winner = 0
    if FF_ES_on then
        if FF_ES_goesOn then
            set FF_ES_won = true
            set FF_ES_stays = FF_CFG_END_SCREEN_ON
        endif
        return
    endif
    call FF_WN_DropSamples()
    call FF_WN_Track()
    set FF_WN_count = 0
    loop
        exitwhen team > 4
        if not END_TeamAllInactive(team) then
            call FF_WN_AddTeam(team)
            set winner = team
        endif
        set team = team + 1
    endloop
    // everybody is out: the map lets team 1 win
    set winner = IMaxBJ(1, winner)
    if FF_ES_striker != null then
        call FF_ML_NoteRaze(FF_st_Slot(FF_ES_striker))
    endif
    call FF_ML_Freeze(winner)
    call FF_EV_FromLog(winner)
    if FF_CFG_END_SCREEN_ON then
        call FF_ES_Start(false)
    endif
endfunction

// Shows the end screen with a made-up match that `team` won, in the running game (debug mode).
function FF_ES_Try takes integer team returns nothing
    if FF_ES_on then
        return
    endif
    call FF_WN_DropSamples()
    call FF_WN_Track()
    call FF_WN_Samples()
    // watching is not being away: a tester who has no hero yet stays in the game
    set FF_AFK_KICK = 36000.0
    set FF_WN_count = 0
    call FF_WN_AddTeam(team)
    call FF_EV_Sample(team)
    call FF_ES_Start(true)
endfunction

// Called by name from FF_MapInit (90-start.j).
function FF_ES_Init takes nothing returns nothing
    local trigger keys = CreateTrigger()
    local integer i = 0
    call FF_ML_Init()
    call FF_WN_Init()
    set FF_ES_timer = CreateTimer()
    set FF_ES_wait = CreateTimer()
    set FF_FR_clicks = CreateTrigger()
    call TriggerAddAction(FF_FR_clicks, function FF_ES_OnClick)
    set FF_FR_wheels = CreateTrigger()
    call TriggerAddAction(FF_FR_wheels, function FF_ES_OnWheel)
    loop
        exitwhen i >= FF_ES_WATCHERS
        call BlzTriggerRegisterPlayerKeyEvent(keys, Player(i), OSKEY_LEFT, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(keys, Player(i), OSKEY_RIGHT, 0, true)
        call BlzTriggerRegisterPlayerKeyEvent(keys, Player(i), OSKEY_TAB, 0, true)
        set i = i + 1
    endloop
    call TriggerAddAction(keys, function FF_ES_OnKey)
    call TimerStart(CreateTimer(), 1.0, false, function FF_EP_Init)
    set keys = null
endfunction
