// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS) — the Leaver Gold bar: a small see-through panel centred just
// above the minimap with a gold coin and two short buttons, for a team with a leaver whose base still stands, once
// pooling is open. Each time the bar appears, the team is told once where it is.
//
//   Auto    a switch for the whole team, green when on and gray when off: every second the gold of the team's
//           leavers goes to the team's active players, in equal shares.
//   Split   once: the gold the team's leavers hold right now goes to the team's active players, in equal shares.
//
// A leaver left the game or was kicked (votekick, AFK) and is still in the game: their base stands. The bar shows only
// to the players of such a team, for one leaver or two, and hides once every leaver's base is gone. It waits for
// pooling to open, like -pool and F3 (FFR4_PoolingAllowed), so in a No-Pool game it never shows. No building changes
// owner, so upgrades, spawns and elimination stay the leaver's own; gold sent to a leaver arrives as always. The
// Destroyer's "destroy" (A06W) and "collect gold" (A08D) keep working. Gold moved here counts as inherited (inh_out /
// inh_in, 15-stats.j).
//
// In debug mode, -leaver (50-debug.j) marks a player as a leaver for this bar only (FF_LG_testLeaver), so the bar can
// be tried with computer players, who never leave.
//
// The result file's `use ... cmd` counters record who used which way, per player: lgauto (switched Auto on),
// lgsplit, lgdestroy (A06W cast) and lgcollect (A08D cast).

globals
    boolean array FF_LG_auto
    boolean array FF_LG_show
    boolean array FF_LG_shown
    boolean array FF_LG_testLeaver
    trigger FF_LG_clicks = null
    framehandle FF_LG_bar = null
    // set while something else has the whole screen (49c-winners.j)
    boolean FF_LG_away = false
    framehandle FF_LG_autoBtn = null
    framehandle FF_LG_autoText = null
    framehandle FF_LG_splitBtn = null
    integer FF_LG_cmd = 0
    constant integer FF_LG_AUTO = 0
    constant integer FF_LG_SPLIT = 1
    constant integer FF_LG_DESTROY = 2
    constant integer FF_LG_COLLECT = 3
    constant string FF_LG_COIN_ICON = "UI\\Feedback\\Resources\\ResourceGold.blp"
    constant string FF_LG_FONT = "Fonts\\FRIZQT__.TTF"
    constant real FF_LG_FONT_SIZE = 0.009
    constant real FF_LG_PAD = 0.005
    constant real FF_LG_GAP = 0.003
    constant real FF_LG_COIN = 0.012
    constant real FF_LG_BUTTON_W = 0.036
    constant real FF_LG_BUTTON_H = 0.017
    constant real FF_LG_BAR_W = 0.100
    constant real FF_LG_BAR_H = 0.023
endglobals

// A player of slot `pn` (1-12) who left or was kicked, is still in the game and whose base stands.
function FF_LG_IsLeaver takes integer pn returns boolean
    local player p = ConvertedPlayer(pn)
    local boolean gone = udg_leave_or_votekick[pn] or FF_LG_testLeaver[pn] or GetPlayerSlotState(p) != PLAYER_SLOT_STATE_PLAYING
    set p = null
    return gone and udg_player_active[pn] and FF_UnitAlive(udg_base[pn])
endfunction

// A player of slot `pn` (1-12) who plays on: still in the game and at the keyboard.
function FF_LG_IsReceiver takes integer pn returns boolean
    return udg_player_active[pn] and not udg_leave_or_votekick[pn] and not FF_LG_testLeaver[pn] and GetPlayerSlotState(ConvertedPlayer(pn)) == PLAYER_SLOT_STATE_PLAYING
endfunction

// The team (1-4) of the local player, 0 for an observer.
function FF_LG_LocalTeam takes nothing returns integer
    local integer pn = GetPlayerId(GetLocalPlayer()) + 1
    if pn < 1 or pn > 12 then
        return 0
    endif
    return udg_teamnumber[pn]
endfunction

// Adds one to the result file's cmd counter `which` (FF_LG_AUTO ...) of slot `pn`.
function FF_LG_Count takes integer pn, integer which returns nothing
    call FF_us_Add(pn, FF_US_CMD, FF_LG_cmd + which)
endfunction

// Moves the gold of leaver `leaver` to the active players of its team in equal shares; what does not divide stays.
// Returns the gold moved.
function FF_LG_Pay takes integer leaver returns integer
    local player from = ConvertedPlayer(leaver)
    local integer team = udg_teamnumber[leaver]
    local integer gold = GetPlayerState(from, PLAYER_STATE_RESOURCE_GOLD)
    local integer count = 0
    local integer share
    local integer pn = 1
    loop
        exitwhen pn > 12
        if pn != leaver and udg_teamnumber[pn] == team and FF_LG_IsReceiver(pn) then
            set count = count + 1
        endif
        set pn = pn + 1
    endloop
    if count == 0 or gold < count then
        set from = null
        return 0
    endif
    set share = gold / count
    set pn = 1
    loop
        exitwhen pn > 12
        if pn != leaver and udg_teamnumber[pn] == team and FF_LG_IsReceiver(pn) then
            call AdjustPlayerStateBJ(share, ConvertedPlayer(pn), PLAYER_STATE_RESOURCE_GOLD)
            set FF_st_inhIn[pn] = FF_st_inhIn[pn] + share
        endif
        set pn = pn + 1
    endloop
    call SetPlayerState(from, PLAYER_STATE_RESOURCE_GOLD, gold - share * count)
    set FF_st_inhOut[leaver] = FF_st_inhOut[leaver] + share * count
    set from = null
    return share * count
endfunction

// Moves the gold of every leaver of team `team`. Returns the gold moved.
function FF_LG_PayTeam takes integer team returns integer
    local integer total = 0
    local integer pn = 1
    loop
        exitwhen pn > 12
        if udg_teamnumber[pn] == team and FF_LG_IsLeaver(pn) then
            set total = total + FF_LG_Pay(pn)
        endif
        set pn = pn + 1
    endloop
    return total
endfunction

// Shows the bar to the local player when their team has it and nothing covers the screen, with Auto green (on) or gray (off). Changes only what the
// local player sees.
function FF_LG_Refresh takes nothing returns nothing
    local integer team = FF_LG_LocalTeam()
    local boolean on = team > 0 and FF_LG_auto[team]
    if FF_LG_bar == null then
        return
    endif
    call BlzFrameSetVisible(FF_LG_bar, team > 0 and FF_LG_show[team] and not FF_LG_away)
    if on then
        call BlzFrameSetText(FF_LG_autoText, "|cff00ff00Auto|r")
    else
        call BlzFrameSetText(FF_LG_autoText, "|cff909090Auto|r")
    endif
endfunction

// A short button on the bar, `x` from its left edge, with its text on a small label; returns the label.
function FF_LG_Button takes framehandle button, real x, string text returns framehandle
    local framehandle label = BlzCreateFrameByType("TEXT", "FFLeaverGoldLabel", button, "", 0)
    call BlzFrameSetPoint(button, FRAMEPOINT_LEFT, FF_LG_bar, FRAMEPOINT_LEFT, x, 0.0)
    call BlzFrameSetSize(button, FF_LG_BUTTON_W, FF_LG_BUTTON_H)
    call BlzFrameSetText(button, "")
    call BlzFrameSetAllPoints(label, button)
    call BlzFrameSetEnable(label, false)
    call BlzFrameSetFont(label, FF_LG_FONT, FF_LG_FONT_SIZE, 0)
    call BlzFrameSetTextAlignment(label, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
    call BlzFrameSetText(label, text)
    call BlzTriggerRegisterFrameEvent(FF_LG_clicks, button, FRAMEEVENT_CONTROL_CLICK)
    return label
endfunction

// Creates the bar, hidden, on every player's game (frames for one player only desync): a see-through menu panel
// centred just above the minimap, a spot on screen at every window size. A gold coin marks it; Auto and Split are
// short buttons next to it.
function FF_LG_Create takes nothing returns nothing
    local framehandle ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
    local framehandle coin
    local framehandle split
    local real x = FF_LG_PAD + FF_LG_COIN + FF_LG_GAP
    // the menu templates (EscMenuControlBackdropTemplate); the zoom slider loads the same file
    call BlzLoadTOCFile("MiniFootsUI.toc")
    set FF_LG_bar = BlzCreateFrame("EscMenuControlBackdropTemplate", ui, 0, 0)
    call BlzFrameSetSize(FF_LG_bar, FF_LG_BAR_W, FF_LG_BAR_H)
    call BlzFrameSetPoint(FF_LG_bar, FRAMEPOINT_BOTTOM, BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP, 0), FRAMEPOINT_TOP, 0.0, 0.004)
    call BlzFrameSetLevel(FF_LG_bar, 20)
    set coin = BlzCreateFrameByType("BACKDROP", "FFLeaverGoldCoin", FF_LG_bar, "", 0)
    call BlzFrameSetPoint(coin, FRAMEPOINT_LEFT, FF_LG_bar, FRAMEPOINT_LEFT, FF_LG_PAD, 0.0)
    call BlzFrameSetSize(coin, FF_LG_COIN, FF_LG_COIN)
    call BlzFrameSetTexture(coin, FF_LG_COIN_ICON, 0, true)
    set FF_LG_autoBtn = BlzCreateFrame("ScriptDialogButton", FF_LG_bar, 0, 0)
    set FF_LG_autoText = FF_LG_Button(FF_LG_autoBtn, x, "|cff909090Auto|r")
    set FF_LG_splitBtn = BlzCreateFrame("ScriptDialogButton", FF_LG_bar, 0, 1)
    set split = FF_LG_Button(FF_LG_splitBtn, x + FF_LG_BUTTON_W + FF_LG_GAP, "Split")
    call BlzFrameSetVisible(FF_LG_bar, false)
    set ui = null
    set coin = null
    set split = null
endfunction

// Every second: which teams have the bar, Auto's payments, and the bar itself (created the first time it is needed).
function FF_LG_Tick takes nothing returns nothing
    local integer team = 1
    local integer pn
    local boolean any = false
    loop
        exitwhen team > 4
        set FF_LG_show[team] = false
        if FFR4_PoolingAllowed() then
            set pn = 1
            loop
                exitwhen pn > 12
                if udg_teamnumber[pn] == team and FF_LG_IsLeaver(pn) then
                    set FF_LG_show[team] = true
                endif
                set pn = pn + 1
            endloop
        endif
        if FF_LG_show[team] and not FF_LG_shown[team] then
            call DisplayTimedTextToForce(udg_team[team], 10.0, "|cffffcc00Leaver Gold:|r the |cffffcc00gold coin|r bar above the minimap is ready: |cff00ff00Auto|r or |cffffcc00Split|r.")
        endif
        set FF_LG_shown[team] = FF_LG_show[team]
        if FF_LG_show[team] and FF_LG_auto[team] then
            call FF_LG_PayTeam(team)
        endif
        set any = any or FF_LG_show[team]
        set team = team + 1
    endloop
    if any and FF_LG_bar == null then
        call FF_LG_Create()
    endif
    call FF_LG_Refresh()
endfunction

// A click on Auto or Split, by a player of a team that has the bar.
function FF_LG_Click takes nothing returns nothing
    local framehandle clicked = BlzGetTriggerFrame()
    local player p = GetTriggerPlayer()
    local integer pn = GetPlayerId(p) + 1
    local integer team
    local integer gold
    if GetLocalPlayer() == p then
        call BlzFrameSetEnable(clicked, false)
        call BlzFrameSetEnable(clicked, true)
    endif
    if pn >= 1 and pn <= 12 then
        set team = udg_teamnumber[pn]
        if team >= 1 and team <= 4 and FF_LG_show[team] and FF_LG_IsReceiver(pn) then
            if clicked == FF_LG_autoBtn then
                set FF_LG_auto[team] = not FF_LG_auto[team]
                if FF_LG_auto[team] then
                    call FF_LG_Count(pn, FF_LG_AUTO)
                    call FF_LG_PayTeam(team)
                    call DisplayTimedTextToForce(udg_team[team], 8.0, "|cffffcc00Leaver Gold:|r " + udg_orig_player_name[pn] + " switched |cff00ff00Auto|r on: the leaver's gold now goes to you every second.")
                else
                    call DisplayTimedTextToForce(udg_team[team], 8.0, "|cffffcc00Leaver Gold:|r " + udg_orig_player_name[pn] + " switched Auto off.")
                endif
            elseif clicked == FF_LG_splitBtn then
                call FF_LG_Count(pn, FF_LG_SPLIT)
                set gold = FF_LG_PayTeam(team)
                call DisplayTimedTextToForce(udg_team[team], 8.0, "|cffffcc00Leaver Gold:|r " + udg_orig_player_name[pn] + " split " + I2S(gold) + " gold.")
            endif
            call FF_LG_Refresh()
        endif
    endif
    set clicked = null
    set p = null
endfunction

// The Destroyer's "destroy" and "collect gold", counted for the player who cast them.
function FF_LG_OnSpell takes nothing returns nothing
    local integer pn = GetPlayerId(GetTriggerPlayer()) + 1
    if pn < 1 or pn > 12 then
        return
    endif
    if GetSpellAbilityId() == 'A06W' then
        call FF_LG_Count(pn, FF_LG_DESTROY)
    elseif GetSpellAbilityId() == 'A08D' and FFR4_PoolingAllowed() then
        call FF_LG_Count(pn, FF_LG_COLLECT)
    endif
endfunction

// Called from FF_MapInit (90-start.j).
function FF_LG_Init takes nothing returns nothing
    local trigger spells = CreateTrigger()
    // the "#" keeps chat from matching these counters; the result file shows them without it
    set FF_LG_cmd = FF_us_cmdN
    call FF_us_SetCommands("#lgauto #lgsplit #lgdestroy #lgcollect")
    set FF_LG_clicks = CreateTrigger()
    call TriggerAddAction(FF_LG_clicks, function FF_LG_Click)
    call TriggerRegisterAnyUnitEventBJ(spells, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddAction(spells, function FF_LG_OnSpell)
    call TimerStart(CreateTimer(), 1.00, true, function FF_LG_Tick)
    set spells = null
endfunction
