// e2e scenario "veils": a stage to look at the veils (projects/799x/addons/52e-skins-veils.j) and to find a hero's place.
// The map's own addons come after this script, so their functions are called by name. The client watches from an observer slot and types what to show.
//   !h <n> [facing]        hero n of the roster alone on the stage
//   !g <n> <count>         heroes n.. in a row, each of another player
//   !v <style>             everybody's style; !x <slot> <style> one player's; !w <0|1> hides or shows veils here
//   !t <high> <size %> <0 head|1 overhead> <0|1 in front>   the first hero's place
//   !i <what>              FF_VT_Try
//   !o <x>                 where the stage is (the match takes heroes off the green field later on: use 1700)
//   !a <animation>         the heroes' animation
//   !e <angle> <distance> <turn> <height> the camera
//   !q <0|1>               the game's own interface off or on

globals
    unit array FF_VT_u
    real array FF_VT_arg
    integer FF_VT_n = 0
    real FF_VT_x = 2350.0
    real FF_VT_angle = 335.0
    real FF_VT_dist = 700.0
    real FF_VT_turn = 90.0
    real FF_VT_high = 90.0
endglobals

function FF_VT_Args takes string s returns nothing
    local integer i = 0
    local integer n = 0
    local string word = ""
    loop
        exitwhen i > StringLength(s)
        if i == StringLength(s) or SubString(s, i, i + 1) == " " then
            set FF_VT_arg[n] = S2R(word)
            set n = n + 1
            set word = ""
        else
            set word = word + SubString(s, i, i + 1)
        endif
        set i = i + 1
    endloop
    loop
        exitwhen n > 6
        set FF_VT_arg[n] = 0.0
        set n = n + 1
    endloop
endfunction

function FF_VT_Show takes integer first, integer count, real facing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_VT_n
        call RemoveUnit(FF_VT_u[i])
        set i = i + 1
    endloop
    set FF_VT_n = count
    set i = 0
    loop
        exitwhen i >= count
        set FF_VT_u[i] = CreateUnit(Player(ModuloInteger(i, 12)), udg_hero_type[first + i], FF_VT_x + (i - (count - 1) / 2.0) * 190.0, -270.0, facing)
        call SetUnitInvulnerable(FF_VT_u[i], true)
        call SetUnitPathing(FF_VT_u[i], false)
        call SetUnitX(FF_VT_u[i], FF_VT_x + (i - (count - 1) / 2.0) * 190.0)
        call SetUnitY(FF_VT_u[i], -270.0)
        set i = i + 1
    endloop
    call ExecuteFunc("FF_VL_Refresh")
endfunction

function FF_VT_Camera takes nothing returns nothing
    call SetCameraField(CAMERA_FIELD_ANGLE_OF_ATTACK, FF_VT_angle, 0.0)
    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, FF_VT_dist, 0.0)
    call SetCameraField(CAMERA_FIELD_ROTATION, FF_VT_turn, 0.0)
    call SetCameraField(CAMERA_FIELD_ZOFFSET, FF_VT_high, 0.0)
    call SetCameraField(CAMERA_FIELD_FARZ, 9000.0, 0.0)
    call SetCameraPosition(FF_VT_x, -270.0)
endfunction

// The choice of the player of slot `slot`, as their computer would send it.
function FF_VT_Choose takes integer slot, integer option, string value returns nothing
    set FF_SO_theirs[slot * FF_SO_MAX + option] = value
endfunction

function FF_VT_Style takes integer style returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        call FF_VT_Choose(slot, FF_SO_SKIN_VEIL, I2S(style))
        set slot = slot + 1
    endloop
endfunction

// Gives the first hero's type another place, as FF_VL_Place and FF_VL_PlaceFront do.
function FF_VT_Place takes nothing returns nothing
    local integer id = GetUnitTypeId(FF_VT_u[0])
    local real size = FF_VT_arg[1] / 100.0
    if FF_VT_arg[2] == 1.0 then
        call SaveStr(FF_VL_places, id, 0, "overhead")
    else
        call SaveStr(FF_VL_places, id, 0, "head")
    endif
    call SaveInteger(FF_VL_places, id, 1, R2I((FF_VT_arg[0] / size - FF_VL_LOW) / FF_VL_STEP + 0.5) + R2I(FF_VT_arg[3]) * FF_VL_FRONT)
    call SaveReal(FF_VL_places, id, 2, size)
    // every hero is dressed anew
    set FF_SK_turns = FF_SK_turns + 1
endfunction

function FF_VT_Animate takes string name returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_VT_n
        call SetUnitAnimation(FF_VT_u[i], name)
        set i = i + 1
    endloop
endfunction

// What a game does to a hero: 1 invisible, 2 visible again, 3 its own mirror images, 4 hexed, 5 a demon's shape, 6 dead,
// 7 alive again, 8 hidden, 9 shown, 10 an illusion from a wand, 11 a Robo-Goblin.
function FF_VT_Try takes integer what returns nothing
    local unit u = FF_VT_u[0]
    local unit d
    if what == 1 then
        call UnitAddAbility(u, 'Apiv')
    elseif what == 2 then
        call UnitRemoveAbility(u, 'Apiv')
    elseif what == 3 then
        call UnitAddAbility(u, 'AOmi')
        call SetUnitState(u, UNIT_STATE_MANA, 1000.0)
        call FF_E2E_Row("mirror image," + FF_E2E_Bool(IssueImmediateOrder(u, "mirrorimage")))
    elseif what == 4 or what == 10 then
        call SetUnitInvulnerable(u, false)
        if what == 4 then
            set d = CreateUnit(Player(11), 'O006', GetUnitX(u) + 250.0, -270.0, 180.0)
            call UnitAddAbility(d, 'AOhx')
            call SetUnitState(d, UNIT_STATE_MANA, 1000.0)
            call FF_E2E_Row("hex," + FF_E2E_Bool(IssueTargetOrder(d, "hex", u)))
        else
            set d = CreateUnit(GetOwningPlayer(u), 'O006', GetUnitX(u) + 250.0, -270.0, 180.0)
            call UnitAddAbility(d, 'AIil')
            call FF_E2E_Row("illusion," + FF_E2E_Bool(IssueTargetOrderById(d, 852274, u)))
        endif
        call UnitApplyTimedLife(d, 'BTLF', 8.0)
    elseif what == 5 then
        call UnitAddAbility(u, 'AEme')
        call SetUnitState(u, UNIT_STATE_MANA, 1000.0)
        call FF_E2E_Row("demon," + FF_E2E_Bool(IssueImmediateOrder(u, "metamorphosis")))
    elseif what == 11 then
        call UnitAddAbility(u, 'ANrg')
        call SetUnitState(u, UNIT_STATE_MANA, 1000.0)
        call FF_E2E_Row("robo-goblin," + FF_E2E_Bool(IssueImmediateOrder(u, "robogoblin")))
    elseif what == 6 then
        call SetUnitInvulnerable(u, false)
        call KillUnit(u)
    elseif what == 7 then
        call ReviveHero(u, FF_VT_x, -270.0, false)
    elseif what == 8 then
        call ShowUnit(u, false)
    elseif what == 9 then
        call ShowUnit(u, true)
    endif
    set u = null
    set d = null
endfunction

function FF_VT_Said takes nothing returns nothing
    local string s = GetEventPlayerChatString()
    local string what = SubString(s, 0, 2)
    local string rest = SubString(s, 3, StringLength(s))
    local string hidden
    call FF_VT_Args(rest)
    if what == "!h" then
        call FF_VT_Show(R2I(FF_VT_arg[0]), 1, 270.0 + FF_VT_arg[1])
    elseif what == "!g" then
        call FF_VT_Show(R2I(FF_VT_arg[0]), R2I(FF_VT_arg[1]), 270.0 + FF_VT_arg[2])
    elseif what == "!v" then
        call FF_VT_Style(R2I(FF_VT_arg[0]))
    elseif what == "!x" then
        call FF_VT_Choose(R2I(FF_VT_arg[0]), FF_SO_SKIN_VEIL, I2S(R2I(FF_VT_arg[1])))
    elseif what == "!w" then
        set hidden = "on"
        if FF_VT_arg[0] == 0.0 then
            set hidden = "off"
        endif
        call FF_VT_Choose(GetPlayerId(GetLocalPlayer()) + 1, FF_SO_SKIN_OTHERS, hidden)
    elseif what == "!t" then
        call FF_VT_Place()
    elseif what == "!i" then
        call FF_VT_Try(R2I(FF_VT_arg[0]))
    elseif what == "!a" then
        call FF_VT_Animate(rest)
    elseif what == "!e" then
        set FF_VT_angle = FF_VT_arg[0]
        set FF_VT_dist = FF_VT_arg[1]
        set FF_VT_turn = FF_VT_arg[2]
        set FF_VT_high = FF_VT_arg[3]
    elseif what == "!o" then
        set FF_VT_x = FF_VT_arg[0]
    elseif what == "!q" then
        call BlzHideOriginFrames(FF_VT_arg[0] == 0.0)
    endif
endfunction

function FF_E2E_HostClick takes nothing returns string
    return ""
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    local trigger t = CreateTrigger()
    call FF_E2E_Row("begin,scenario=veils")
    call TriggerRegisterPlayerChatEvent(t, GetLocalPlayer(), "!", false)
    call TriggerAddAction(t, function FF_VT_Said)
    call FogEnable(false)
    call FogMaskEnable(false)
    call EnableUserControl(true)
    // everybody may wear every style
    set FF_DBG_on = true
    call TimerStart(CreateTimer(), 0.02, true, function FF_VT_Camera)
    call FF_VT_Style(2)
    call FF_VT_Show(1, 1, 270.0)
    set t = null
endfunction
