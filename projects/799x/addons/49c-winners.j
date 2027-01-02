// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the winners' scene, the first page of the end screen (49e-endshow.j).
//
// It takes place on the platform at the right side of the map, the hero showroom. Nobody gets there during a game: it
// stands on cliffs, and after the mass the map kills every unit that enters it (gg_trg_move_unit_hero_showroom).
// A hill of gold wells up there with the winning heroes on it, treasure grows at its sides, and the winners' army cheers
// on a grass hill behind them, all players' units mixed at random: the creeps they still have from the shops behind their
// bases, their tanks, and for the rest the best troops of those who got further than footmen. The beaten heroes lie dead
// in front of the gold. Around it all is a court of the city the map plays in, or a forest (FF_WN_PlaceLand).
// Winners who bought them stand there with their penguins, their Altar of the Gods and the Ring of J33bus as a halo.
//
// The scene is the same on every computer; only the camera and the words follow the page a player is on
// (FF_WN_watching).

globals
    constant real FF_WN_STEP = 0.02
    // the hill's centre and the ground there; the camera looks along the platform to the east
    constant real FF_WN_X = 2350.0
    constant real FF_WN_Y = -270.0
    constant real FF_WN_GROUND = 256.0
    // how far the hill comes out of the ground (its shape: tools/hoard/make_hoard.py, FF_WN_High)
    constant real FF_WN_RISE = 115.0
    // the title drops from this many times its size
    constant real FF_WN_DROP = 1.8
    // how many troops stand behind the winners, besides their creeps and tanks
    integer FF_WN_troops = FF_CFG_WINNERS_TROOPS
    // what surrounds the scene (FF_WN_PlaceLand): "city" or "forest"
    string FF_WN_scene = FF_CFG_WINNERS_SCENE
    constant integer FF_WN_COLUMNS = 11
    // where the camera's flight ends: its height, distance and angle
    real FF_WN_eyeHigh = 115.0
    real FF_WN_eyeFar = 1260.0
    real FF_WN_eyeAngle = 345.0
    constant integer FF_WN_TIMERS = 7
    // what each slot (1-12) is shown with: the last hero type and the last troop (udg_spawn_unit index, 0 = footman)
    integer array FF_WN_heroId
    integer array FF_WN_troop
    // whether that hero, that troop is made up (debug mode)
    boolean array FF_WN_heroSampled
    boolean array FF_WN_troopSampled
    // the winners in the scene, from the left
    integer FF_WN_count = 0
    integer array FF_WN_slot
    unit array FF_WN_hero
    real array FF_WN_heroHigh
    // the scene
    real FF_WN_clock = -1.0
    integer FF_WN_ticks = 0
    timer FF_WN_timer = null
    // whether this computer's player is on the page with the scene
    boolean FF_WN_watching = false
    constant real FF_WN_FALL = 1.4
    group FF_WN_cast = null
    group FF_WN_army = null
    group FF_WN_fallen = null
    group FF_WN_hidden = null
    // the army before it is placed: whose unit, and which
    integer array FF_WN_armySlot
    integer array FF_WN_armyId
    integer FF_WN_armySize = 0
    // the winners whose troops are shown
    integer FF_WN_techeds = 0
    integer array FF_WN_teched
    // at most this many living creeps and tanks are shown; they stand among the first troops, where
    // the heroes do not hide them: from the second row on
    constant integer FF_WN_CREEPS = 30
    constant integer FF_WN_FRONT = 18
    // a player who called a tank (Tank Token) is shown with one, also when it is lost
    boolean array FF_WN_usedTank
    integer FF_WN_priests = 0
    // places for penguins on the gold that are still free
    integer FF_WN_goldPlaces = 0
    integer FF_WN_tanks = 0
    effect FF_WN_hill = null
    integer FF_WN_props = 0
    effect array FF_WN_prop
    real array FF_WN_propScale
    real array FF_WN_propAt
    // how high above the ground it stands
    real array FF_WN_propHigh
    // the halo of a winner with the Ring of J33bus
    effect array FF_WN_halo
    // the words over the scene
    framehandle FF_WN_title = null
    framehandle array FF_WN_plate
    // what the running game gets back after a scene in debug mode
    timerdialog array FF_WN_window
    timer array FF_WN_windowClock
    boolean array FF_WN_windowShown
    // gives them back one after the other, FF_WN_windowNext is the next one's turn
    timer FF_WN_windowTimer = null
    integer FF_WN_windowNext = 0
    real array FF_WN_bound
    real FF_WN_hour = 12.0
    boolean FF_WN_fog = true
    boolean FF_WN_mask = true
    real FF_WN_consoleW = 0.0
    real FF_WN_consoleH = 0.0
    real FF_WN_eyeX = 0.0
    real FF_WN_eyeY = 0.0
    // how far away the player had the camera
    real FF_WN_zoom = 0.0
endglobals

// 0 before `start`, 1 after `start` + `length`, and quick at first, slow at the end in between.
function FF_WN_Ease takes real start, real length returns real
    local real t = (FF_WN_clock - start) / length
    if t <= 0.0 then
        return 0.0
    elseif t >= 1.0 then
        return 1.0
    endif
    return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t)
endfunction

// Whether the clock reaches `at` with this step.
function FF_WN_Reaches takes real at returns boolean
    return FF_WN_clock >= at and FF_WN_clock - FF_WN_STEP < at
endfunction

// How high the hill is `dy` beside its centre.
function FF_WN_High takes real dy returns real
    local real r = RAbsBJ(dy) / 560.0
    local real slope = RMaxBJ(0.0, (r - 0.3) / 0.7)
    local real dents = Sin(1.0) * Cos(dy / 23.0) * 4.0 - Sin(dy / 13.0) * 2.0
    return 92.0 * (1.0 - 0.2 * r) * (1.0 + Cos(bj_PI * slope)) / 2.0 + dents * (1.0 - r * r) - 4.0 * r
endfunction

// How high the grass hill behind the gold is, `dx` behind and `dy` beside the gold's centre (its shape: rise_high in
// tools/hoard/make_hoard.py).
function FF_WN_Rise takes real dx, real dy returns real
    return RMinBJ((dx - 190.0) * 0.36, 200.0) * (1.0 - 0.2 * (dy / 560.0) * (dy / 560.0))
endfunction

// Takes an effect out of the picture at once, without its closing animation.
function FF_WN_Remove takes effect e returns nothing
    call BlzSetSpecialEffectZ(e, -2000.0)
    call DestroyEffect(e)
endfunction

//===========================================================================
// Who is shown with what
//===========================================================================
// Remembers every player's hero and troop, because both may be gone when the game ends.
function FF_WN_Track takes nothing returns nothing
    local integer slot = 1
    local integer id
    loop
        exitwhen slot > 12
        set id = GetUnitTypeId(udg_herO[slot])
        if id != 0 then
            set FF_WN_heroId[slot] = id
        endif
        set id = FF_ML_TroopOfBase(GetUnitTypeId(udg_base[slot]))
        if id != 0 then
            set FF_WN_troop[slot] = id
        endif
        set slot = slot + 1
    endloop
endfunction

// Remembers who called a tank.
function FF_WN_OnSummon takes nothing returns nothing
    if GetUnitTypeId(GetSummonedUnit()) == 'hmtt' then
        set FF_WN_usedTank[GetPlayerId(GetOwningPlayer(GetSummonedUnit())) + 1] = true
    endif
endfunction

// The unit that stands for a player's army. A footman never does: he is shown as one of the strongest units, which only
// happens when nobody in the winning team got further (FF_WN_FindTeched).
function FF_WN_TroopId takes integer slot returns integer
    local integer other = ModuloInteger(slot, 3)
    if FF_WN_troop[slot] != 0 then
        return udg_spawn_unit[FF_WN_troop[slot]]
    elseif other == 0 then
        return 'h014'
    elseif other == 1 then
        return 'e004'
    endif
    return 'u009'
endfunction

// Adds the players of a team who have a hero to the winners.
function FF_WN_AddTeam takes integer team returns nothing
    local integer slot = team * 3 - 2
    loop
        exitwhen slot > team * 3
        if FF_WN_heroId[slot] != 0 then
            set FF_WN_slot[FF_WN_count] = slot
            set FF_WN_count = FF_WN_count + 1
        endif
        set slot = slot + 1
    endloop
endfunction

//===========================================================================
// The cast and the treasure
//===========================================================================
// Brings a unit into the scene, where it stands still and looks at the camera. It is neutral and only wears its player's
// colour: the map kills players' units in the showroom and removes all units of players who are out.
function FF_WN_Actor takes integer slot, integer id, real x, real y, real high returns unit
    local unit u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), id, x, y, 180.0)
    call SetUnitColor(u, GetPlayerColor(Player(slot - 1)))
    call SetUnitInvulnerable(u, true)
    call SetUnitPathing(u, false)
    call UnitAddAbility(u, 'Aloc')
    call UnitAddAbility(u, 'Amrf')
    call UnitRemoveAbility(u, 'Amrf')
    call PauseUnit(u, true)
    call SetUnitX(u, x)
    call SetUnitY(u, y)
    call SetUnitFlyHeight(u, high + GetUnitDefaultFlyHeight(u), 0.0)
    call GroupAddUnit(FF_WN_cast, u)
    set bj_lastCreatedUnit = u
    set u = null
    return bj_lastCreatedUnit
endfunction

// Makes a hero `factor` times as large as in the game.
function FF_WN_Resize takes unit hero, real factor returns nothing
    local real scale = BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE) * factor
    call SetUnitScale(hero, scale, scale, scale)
endfunction

// Puts the winners side by side where the hill will rise.
function FF_WN_PlaceHeroes takes nothing returns nothing
    local integer i = 0
    local real gap = 190.0
    local real dy
    if FF_WN_count > 3 then
        set gap = 130.0
    endif
    loop
        exitwhen i >= FF_WN_count
        set dy = ((FF_WN_count - 1) / 2.0 - i) * gap
        set FF_WN_heroHigh[i] = FF_WN_High(dy)
        set FF_WN_hero[i] = FF_WN_Actor(FF_WN_slot[i], FF_WN_heroId[FF_WN_slot[i]], FF_WN_X, FF_WN_Y + dy, 0.0)
        call FF_WN_Resize(FF_WN_hero[i], 1.25)
        set i = i + 1
    endloop
endfunction

// Whether the player in this slot stands on the hill.
function FF_WN_IsWinner takes integer slot returns boolean
    local integer i = 0
    loop
        exitwhen i >= FF_WN_count
        if FF_WN_slot[i] == slot then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

// Lays the heroes of everybody else dead on the floor in front of the hill, side by side. They fall while the screen
// is still black.
function FF_WN_PlaceFallen takes nothing returns nothing
    local integer slot = 1
    local integer total = 0
    local integer i = 0
    local real gap
    local unit u
    loop
        exitwhen slot > 12
        if FF_WN_heroId[slot] != 0 and not FF_WN_IsWinner(slot) then
            set total = total + 1
        endif
        set slot = slot + 1
    endloop
    set gap = RMinBJ(150.0, 800.0 / IMaxBJ(1, total))
    set slot = 1
    loop
        exitwhen slot > 12
        if FF_WN_heroId[slot] != 0 and not FF_WN_IsWinner(slot) then
            set u = FF_WN_Actor(slot, FF_WN_heroId[slot], FF_WN_X - 385.0 - 55.0 * ModuloInteger(i, 2), FF_WN_Y + ((total - 1) / 2.0 - i) * gap, 0.0)
            call BlzSetUnitFacingEx(u, GetRandomReal(110.0, 250.0))
            call FF_WN_Resize(u, 0.62)
            call SetUnitVertexColor(u, 190, 190, 190, 255)
            call SetUnitAnimation(u, "death")
            call SetUnitTimeScale(u, 5.0)
            call GroupAddUnit(FF_WN_fallen, u)
            set i = i + 1
        endif
        set slot = slot + 1
    endloop
    set u = null
endfunction

// Whether the creep shops behind the bases (n00R, n02U, n03L) sell this unit.
function FF_WN_IsCreep takes integer id returns boolean
    if id == 'hrdh' or id == 'n00Q' or id == 'uobs' or id == 'n00S' or id == 'h00R' or id == 'n005' or id == 'o00H' then
        return true
    elseif id == 'o00A' or id == 'h000' or id == 'n006' or id == 'n00A' or id == 'n052' or id == 'o00K' or id == 'n011' then
        return true
    endif
    return id == 'n00T' or id == 'n033' or id == 'h03B' or id == 'nws1' or id == 'n001' or id == 'ushd' or id == 'n03M'
endfunction

function FF_WN_Enlist takes integer slot, integer id returns nothing
    set FF_WN_armySlot[FF_WN_armySize] = slot
    set FF_WN_armyId[FF_WN_armySize] = id
    set FF_WN_armySize = FF_WN_armySize + 1
endfunction

// Enlists a living creep or tank.
function FF_WN_EnlistLiving takes nothing returns nothing
    local unit u = GetEnumUnit()
    local integer id = GetUnitTypeId(u)
    if FF_WN_armySize < FF_WN_CREEPS and GetWidgetLife(u) > 0.405 and not IsUnitIllusion(u) and (id == 'hmtt' or FF_WN_IsCreep(id)) then
        if id == 'h00R' then
            set FF_WN_priests = FF_WN_priests + 1
        elseif id == 'hmtt' then
            set FF_WN_tanks = FF_WN_tanks + 1
        endif
        call FF_WN_Enlist(GetPlayerId(GetOwningPlayer(u)) + 1, id)
    endif
    set u = null
endfunction

// The match's key items, 0 to 6 (their names: FF_EP_ItemName in 49d-endpages.j).
function FF_WN_KeyItem takes integer n returns integer
    if n == 0 then
        return 'I002'
    elseif n == 1 then
        return 'I01Z'
    elseif n == 2 then
        return 'I048'
    elseif n == 3 then
        return 'o00B'
    elseif n == 4 then
        return 'I033'
    elseif n == 5 then
        return 'I00I'
    endif
    return 'I005'
endfunction

// How many of a key item a player bought in this game; 1 when only a made-up match says so.
function FF_WN_Bought takes integer slot, integer id returns integer
    local integer n = LoadInteger(FF_us_ht, FF_us_CountKey(slot, FF_US_ITEM), id) + LoadInteger(FF_us_ht, FF_us_CountKey(slot, FF_US_UNIT), id)
    local integer i = 0
    loop
        exitwhen n > 0 or i >= FF_EV_events
        if FF_EV_eventKind[i] == FF_ML_KEYITEM and FF_EV_eventSlot[i] == slot and FF_EV_eventId[i] == id then
            set n = 1
        endif
        set i = i + 1
    endloop
    return n
endfunction

// How many penguins a player's items called: a Penguin Stone one, a Talisman of Chaos twelve.
function FF_WN_Penguins takes integer slot returns integer
    return FF_WN_Bought(slot, 'I033') + 12 * FF_WN_Bought(slot, 'I00I')
endfunction

// Enlists every creep and tank a player still has, one Priest of Protection and one tank if they had some and lost them
// all, and up to eight of their penguins that do not stand on the gold (FF_WN_PlaceKeepsakes).
function FF_WN_EnlistCreeps takes integer slot returns nothing
    local group g = CreateGroup()
    local integer penguins = FF_WN_Penguins(slot)
    local integer onGold = IMinBJ(penguins, FF_WN_goldPlaces)
    set FF_WN_priests = 0
    set FF_WN_tanks = 0
    call GroupEnumUnitsOfPlayer(g, Player(slot - 1), null)
    call ForGroup(g, function FF_WN_EnlistLiving)
    call DestroyGroup(g)
    if FF_WN_priests == 0 and LoadInteger(FF_us_ht, FF_us_CountKey(slot, FF_US_UNIT), 'h00R') > 0 then
        call FF_WN_Enlist(slot, 'h00R')
    endif
    if FF_WN_tanks == 0 and FF_WN_usedTank[slot] then
        call FF_WN_Enlist(slot, 'hmtt')
    endif
    set FF_WN_goldPlaces = FF_WN_goldPlaces - onGold
    set penguins = IMinBJ(8, penguins - onGold)
    loop
        exitwhen penguins <= 0 or FF_WN_armySize >= FF_WN_CREEPS
        call FF_WN_Enlist(slot, 'n01Z')
        set penguins = penguins - 1
    endloop
    set g = null
endfunction

// Mixes the army's places from `first` to `last` at random.
function FF_WN_Shuffle takes integer first, integer last returns nothing
    local integer pick
    local integer slot
    local integer id
    loop
        exitwhen first >= last
        set pick = GetRandomInt(first, last)
        set slot = FF_WN_armySlot[pick]
        set id = FF_WN_armyId[pick]
        set FF_WN_armySlot[pick] = FF_WN_armySlot[first]
        set FF_WN_armyId[pick] = FF_WN_armyId[first]
        set FF_WN_armySlot[first] = slot
        set FF_WN_armyId[first] = id
        set first = first + 1
    endloop
endfunction

// Takes the turtles out of the army.
function FF_WN_DropTurtles takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_WN_armySize
        if FF_WN_armyId[i] == 'n00Q' then
            set FF_WN_armySize = FF_WN_armySize - 1
            set FF_WN_armySlot[i] = FF_WN_armySlot[FF_WN_armySize]
            set FF_WN_armyId[i] = FF_WN_armyId[FF_WN_armySize]
        else
            set i = i + 1
        endif
    endloop
endfunction

// Finds the winners whose troops make up the army: those who got further than footmen, or everybody when nobody did.
function FF_WN_FindTeched takes nothing returns nothing
    local integer i = 0
    set FF_WN_techeds = 0
    loop
        exitwhen i >= FF_WN_count
        if FF_WN_troop[FF_WN_slot[i]] != 0 then
            set FF_WN_teched[FF_WN_techeds] = FF_WN_slot[i]
            set FF_WN_techeds = FF_WN_techeds + 1
        endif
        set i = i + 1
    endloop
    if FF_WN_techeds == 0 then
        set i = 0
        loop
            exitwhen i >= FF_WN_count
            set FF_WN_teched[i] = FF_WN_slot[i]
            set i = i + 1
        endloop
        set FF_WN_techeds = FF_WN_count
    endif
endfunction

// Gathers the winners' army: their creeps and tanks, then equally many troops of every winner who got further than
// footmen. No turtle comes along when the player named in the settings is a winner.
function FF_WN_GatherArmy takes nothing returns nothing
    local integer i = 0
    local integer creeps
    local boolean turtles = true
    set FF_WN_armySize = 0
    set FF_WN_goldPlaces = FF_WN_count + 1
    if FF_WN_count == 0 then
        return
    endif
    loop
        exitwhen i >= FF_WN_count
        call FF_WN_EnlistCreeps(FF_WN_slot[i])
        if StringCase(FF_ML_Name(FF_WN_slot[i]), false) == FF_CFG_WINNERS_NO_TURTLE_FOR then
            set turtles = false
        endif
        set i = i + 1
    endloop
    if not turtles then
        call FF_WN_DropTurtles()
    endif
    set creeps = FF_WN_armySize
    call FF_WN_FindTeched()
    loop
        exitwhen FF_WN_armySize >= creeps + FF_WN_troops
        set i = FF_WN_teched[ModuloInteger(FF_WN_armySize, FF_WN_techeds)]
        call FF_WN_Enlist(i, FF_WN_TroopId(i))
    endloop
    call FF_WN_Shuffle(creeps, FF_WN_armySize - 1)
    call FF_WN_Shuffle(0, IMaxBJ(creeps, IMinBJ(FF_WN_FRONT, FF_WN_armySize)) - 1)
endfunction

// Lines the army up on the grass hill behind the gold; its last units, all of them troops, form the front row. A
// shade is shown to everybody.
function FF_WN_PlaceArmy takes nothing returns nothing
    local integer i = 0
    local integer place
    local integer row
    local integer wide
    local real x
    local real y
    local unit u
    loop
        exitwhen i >= FF_WN_armySize
        set place = ModuloInteger(i + FF_WN_COLUMNS, FF_WN_armySize)
        set row = place / FF_WN_COLUMNS
        set wide = IMinBJ(FF_WN_COLUMNS, FF_WN_armySize - row * FF_WN_COLUMNS)
        set x = FF_WN_X + 370.0 + row * 120.0 + GetRandomReal(-14.0, 14.0)
        set y = FF_WN_Y + ((wide - 1) / 2.0 - ModuloInteger(place, FF_WN_COLUMNS)) * 100.0 + ModuloInteger(row, 2) * 50.0 - 25.0
        set u = FF_WN_Actor(FF_WN_armySlot[i], FF_WN_armyId[i], x, y, FF_WN_Rise(x - FF_WN_X, y - FF_WN_Y))
        call UnitRemoveAbility(u, 'Agho')
        call GroupAddUnit(FF_WN_army, u)
        set i = i + 1
    endloop
    set u = null
endfunction

// Adds a piece of treasure `dx`, `dy` from the hill's centre; it grows to its size when the scene reaches `at`.
function FF_WN_Prop takes string path, real dx, real dy, real yaw, real scale, real at returns nothing
    set FF_WN_prop[FF_WN_props] = AddSpecialEffect(path, FF_WN_X + dx, FF_WN_Y + dy)
    set FF_WN_propScale[FF_WN_props] = scale
    set FF_WN_propAt[FF_WN_props] = at
    set FF_WN_propHigh[FF_WN_props] = 0.0
    call BlzSetSpecialEffectYaw(FF_WN_prop[FF_WN_props], yaw * bj_DEGTORAD)
    call BlzSetSpecialEffectZ(FF_WN_prop[FF_WN_props], -2000.0)
    set FF_WN_props = FF_WN_props + 1
endfunction

// The same piece on both sides of the hill.
function FF_WN_Pair takes string path, real dx, real dy, real yaw, real scale, real at returns nothing
    call FF_WN_Prop(path, dx, dy, yaw, scale, at)
    call FF_WN_Prop(path, dx, -dy, 360.0 - yaw, scale, at + 0.08)
endfunction

// Chooses what surrounds the scene from its next start on; any other word changes nothing.
function FF_WN_ChooseScene takes string name returns nothing
    if name == "city" or name == "forest" then
        set FF_WN_scene = name
    endif
endfunction

// The city's columns, arch and statues, all the game's own, with room in the middle for the army.
function FF_WN_PlaceColumns takes nothing returns nothing
    call FF_WN_Prop("Doodads\\Cityscape\\Structures\\Archway1\\Archway1.mdl", 1330.0, 0.0, 180.0, 0.72, -1.0)
    call FF_WN_Pair("Doodads\\Cityscape\\Structures\\City_ColumnDouble\\City_ColumnDouble.mdl", 1240.0, 690.0, 180.0, 0.85, -1.0)
    call FF_WN_Pair("Doodads\\Cityscape\\Structures\\City_ColumnDouble\\City_ColumnDouble.mdl", 1040.0, 1080.0, 210.0, 0.85, -1.0)
    call FF_WN_Pair("Doodads\\Cityscape\\Structures\\City_ColumnDouble\\City_ColumnDouble.mdl", 640.0, 1330.0, 225.0, 0.85, -1.0)
    call FF_WN_Pair("Doodads\\Cityscape\\Structures\\City_ColumnSingle\\City_ColumnSingle.mdl", 330.0, 830.0, 180.0, 0.8, -1.0)
    call FF_WN_Pair("Doodads\\Cityscape\\Props\\City_Statue\\City_Statue.mdl", 700.0, 820.0, 205.0, 0.72, -1.0)
endfunction

// The land around the scene, there from the start: the ground and the sky are one model for every scene (SCENES in
// tools/hoard/make_hoard.py).
function FF_WN_PlaceLand takes nothing returns nothing
    call FF_WN_Prop("war3mapImported\\ff" + FF_WN_scene + ".mdx", 0.0, 0.0, 180.0, 1.0, -1.0)
    if FF_WN_scene == "city" then
        call FF_WN_PlaceColumns()
    endif
endfunction

function FF_WN_PlaceTreasure takes nothing returns nothing
    set FF_WN_hill = AddSpecialEffect("war3mapImported\\ffhill.mdx", FF_WN_X, FF_WN_Y)
    call BlzSetSpecialEffectYaw(FF_WN_hill, bj_PI)
    call BlzSetSpecialEffectZ(FF_WN_hill, -2000.0)
    call FF_WN_PlaceLand()
    call FF_WN_Prop("war3mapImported\\ffrise.mdx", 0.0, 0.0, 180.0, 1.0, -1.0)
    call FF_WN_Pair("war3mapImported\\ffhoard.mdx", 170.0, 500.0, 150.0, 1.6, 1.3)
    call FF_WN_Pair("war3mapImported\\ffhoard.mdx", 20.0, 600.0, 200.0, 1.3, 1.5)
    call FF_WN_Pair("war3mapImported\\ffhoard.mdx", -190.0, 470.0, 170.0, 1.1, 1.7)
    call FF_WN_Pair("Objects\\InventoryItems\\TreasureChest\\treasurechest.mdl", -350.0, 240.0, 165.0, 1.4, 1.9)
    call FF_WN_Pair("Doodads\\LordaeronSummer\\Props\\Weapons\\Weapons.mdl", -360.0, 420.0, 160.0, 1.8, 2.0)
    call FF_WN_Pair("Doodads\\LordaeronSummer\\Props\\ArmorRack\\ArmorRack.mdl", -270.0, 600.0, 150.0, 1.8, 2.1)
endfunction

// A living thing or a building of a player among the treasure, `high` above the ground.
function FF_WN_Keepsake takes string path, integer slot, real dx, real dy, real high, real scale returns nothing
    call FF_WN_Prop(path, dx, dy, 180.0, scale, 2.2)
    set FF_WN_propHigh[FF_WN_props - 1] = high
    call BlzSetSpecialEffectColorByPlayer(FF_WN_prop[FF_WN_props - 1], Player(slot - 1))
    call BlzPlaySpecialEffect(FF_WN_prop[FF_WN_props - 1], ANIM_TYPE_STAND)
endfunction

// Shows what the winners bought: their penguins on the gold between the heroes, the Altar of the Gods
// behind the army, and the Ring of J33bus as a halo.
function FF_WN_PlaceKeepsakes takes nothing returns nothing
    local integer i = 0
    local integer penguins = 0
    local integer altars = 0
    local integer n
    local integer slot
    local real gap = 190.0
    local real dy
    if FF_WN_count > 3 then
        set gap = 130.0
    endif
    loop
        exitwhen i >= FF_WN_count
        set slot = FF_WN_slot[i]
        set n = FF_WN_Penguins(slot)
        loop
            exitwhen n <= 0 or penguins > FF_WN_count
            // the places between the heroes and beside them, the second one first
            set dy = (FF_WN_count / 2.0 - ModuloInteger(penguins + 1, FF_WN_count + 1)) * gap
            call FF_WN_Keepsake("units\\critters\\Penguin\\Penguin.mdl", slot, -60.0, dy, FF_WN_High(dy), 2.4)
            set penguins = penguins + 1
            set n = n - 1
        endloop
        if FF_WN_Bought(slot, 'o00B') > 0 and altars < 3 then
            set dy = -330.0 + 330.0 * altars
            call FF_WN_Keepsake("buildings\\orc\\AltarofStorms\\AltarofStorms.mdl", slot, 1010.0, dy, FF_WN_Rise(1010.0, dy), 0.8)
            set altars = altars + 1
        endif
        if FF_WN_Bought(slot, 'I002') > 0 then
            set FF_WN_halo[i] = AddSpecialEffectTarget("war3mapImported\\ffhalo.mdx", FF_WN_hero[i], "overhead")
        endif
        set i = i + 1
    endloop
endfunction

// Hides a unit of the running game. Buildings and the dead stay.
function FF_WN_HideOther takes nothing returns nothing
    local unit u = GetEnumUnit()
    if not IsUnitHidden(u) and FF_UnitAlive(u) and not IsUnitInGroup(u, FF_WN_cast) and not IsUnitType(u, UNIT_TYPE_STRUCTURE) then
        call ShowUnit(u, false)
        call GroupAddUnit(FF_WN_hidden, u)
    endif
    set u = null
endfunction

// Hides everybody who is not part of a scene, all over the map: the war stands still while the end screen is up.
function FF_WN_ClearMap takes nothing returns nothing
    local group g = CreateGroup()
    call GroupEnumUnitsInRect(g, bj_mapInitialPlayableArea, null)
    call ForGroup(g, function FF_WN_HideOther)
    call DestroyGroup(g)
    set g = null
endfunction

//===========================================================================
// The words over the scene
//===========================================================================
function FF_WN_PlateText takes integer i, real x, real y, real w, string template, string color, string text, textaligntype align returns nothing
    call FF_FR_Write(FF_FR_Text(FF_WN_plate[i], x, y, w, 36.0, template, align), color, text)
endfunction

// Puts the pictures of a winner's key items above their plate.
function FF_WN_MakeItems takes integer i, real x, real w returns nothing
    local integer n = 0
    local integer shown = 0
    loop
        exitwhen n > 6 or 44.0 * (shown + 1) > w
        if FF_WN_Bought(FF_WN_slot[i], FF_WN_KeyItem(n)) > 0 then
            call FF_FR_Box(FF_WN_plate[i], x + 44.0 * shown, 706.0, 42.0, 42.0, FF_FR_INK)
            call FF_FR_Box(FF_WN_plate[i], x + 44.0 * shown + 2.0, 708.0, 38.0, 38.0, BlzGetAbilityIcon(FF_WN_KeyItem(n)))
            set shown = shown + 1
        endif
        set n = n + 1
    endloop
endfunction

// Makes the title and one name plate per winner, all hidden, on the first page of the end screen.
function FF_WN_MakeWords takes framehandle page, string title returns nothing
    local integer i = 0
    local integer slot
    local string line
    local real w = 300.0
    local real gap = 316.0
    local real x
    if FF_WN_count > 3 then
        set w = 222.0
        set gap = 230.0
    endif
    set FF_WN_title = FF_FR_Text(page, 240.0, 78.0, 1200.0, 110.0, "Head92", TEXT_JUSTIFY_LEFT)
    call FF_FR_Write(FF_WN_title, FF_FR_WHITE, title)
    call BlzFrameSetVisible(FF_WN_title, false)
    loop
        exitwhen i >= FF_WN_count
        set slot = FF_WN_slot[i]
        set x = 960.0 + (i - (FF_WN_count - 1) / 2.0) * gap - w / 2.0
        set FF_WN_plate[i] = FF_FR_Holder(page)
        set line = FF_EV_HeroLine(slot)
        if FF_WN_count > 3 then
            set line = FF_EV_HeroName(slot)
        endif
        call FF_FR_Box(FF_WN_plate[i], x, 752.0, w, 96.0, FF_FR_INK)
        call FF_FR_Box(FF_WN_plate[i], x, 752.0, w, 8.0, FF_FR_Color(slot))
        call FF_WN_PlateText(i, x + 14.0, 766.0, w - 90.0, "Bold24", FF_FR_WHITE, FF_EV_name[slot], TEXT_JUSTIFY_LEFT)
        call FF_WN_PlateText(i, x + 14.0, 806.0, w - 28.0, "Body18", FF_FR_SOFT, line, TEXT_JUSTIFY_LEFT)
        call FF_WN_PlateText(i, x + w - 114.0, 764.0, 100.0, "Head42", FF_FR_WHITE, I2S(FF_EV_Stat(slot, FF_ML_HKILLS)), TEXT_JUSTIFY_RIGHT)
        call FF_WN_PlateText(i, x + w - 114.0, 806.0, 100.0, "Body18", FF_FR_SOFT, "hero kills", TEXT_JUSTIFY_RIGHT)
        call FF_WN_MakeItems(i, x, w)
        call BlzFrameSetVisible(FF_WN_plate[i], false)
        set i = i + 1
    endloop
endfunction

// The title drops onto the screen, then the plates come up one after the other.
function FF_WN_ShowWords takes nothing returns nothing
    local integer i = 0
    if FF_WN_Reaches(3.0) then
        call BlzFrameSetVisible(FF_WN_title, true)
    endif
    if FF_WN_clock >= 3.0 and FF_WN_clock < 3.5 then
        call BlzFrameSetScale(FF_WN_title, FF_WN_DROP - (FF_WN_DROP - 1.0) * FF_WN_Ease(3.0, 0.3))
    endif
    loop
        exitwhen i >= FF_WN_count
        if FF_WN_Reaches(3.3 + 0.15 * i) then
            call BlzFrameSetVisible(FF_WN_plate[i], true)
        endif
        set i = i + 1
    endloop
endfunction

//===========================================================================
// The game's own interface
//===========================================================================
// Puts the chat into the free room below the pages, or back above the command panel.
function FF_WN_MoveChat takes boolean below returns nothing
    local framehandle chat = BlzGetOriginFrame(ORIGIN_FRAME_CHAT_MSG, 0)
    call BlzFrameClearAllPoints(chat)
    if below then
        call BlzFrameSetAbsPoint(chat, FRAMEPOINT_TOPLEFT, 0.0, 0.097)
        call BlzFrameSetAbsPoint(chat, FRAMEPOINT_BOTTOMRIGHT, 0.422, 0.011)
    else
        call BlzFrameSetAbsPoint(chat, FRAMEPOINT_TOPLEFT, 0.0, 0.35)
        call BlzFrameSetAbsPoint(chat, FRAMEPOINT_BOTTOMRIGHT, 0.4, 0.19)
    endif
    set chat = null
endfunction

// Notes a timer window of the map and whether it is up, once: from then on the scene hides it.
function FF_WN_NoteWindow takes integer i, timerdialog window, timer clock returns nothing
    set FF_WN_windowClock[i] = clock
    if window != FF_WN_window[i] then
        set FF_WN_window[i] = window
        set FF_WN_windowShown[i] = IsTimerDialogDisplayed(window)
    endif
endfunction

// The map's timer windows, with the ones it opens while the scene is on.
function FF_WN_FindWindows takes nothing returns nothing
    call FF_WN_NoteWindow(1, udg_timer_window_repick, udg_timer_repick)
    call FF_WN_NoteWindow(2, udg_timer_window_colossal, udg_timer_colossal)
    call FF_WN_NoteWindow(3, udg_timer_window_trading, udg_timer_trading)
    call FF_WN_NoteWindow(4, udg_timer_window_tech_delay, udg_timer_tech_delay_t1)
    call FF_WN_NoteWindow(5, udg_timer_window_premass, udg_timer_premass)
    call FF_WN_NoteWindow(6, udg_timer_window_mass, udg_timer_mass)
    call FF_WN_NoteWindow(7, udg_timer_window_voting, udg_timer_voting)
endfunction

// Gives the map's next timer window back, unless its time ran out meanwhile. One at a time, or the game puts them on top
// of each other.
function FF_WN_ShowWindow takes nothing returns nothing
    if FF_WN_windowNext > FF_WN_TIMERS then
        call PauseTimer(FF_WN_windowTimer)
        return
    endif
    call TimerDialogDisplay(FF_WN_window[FF_WN_windowNext], FF_WN_windowShown[FF_WN_windowNext] and TimerGetRemaining(FF_WN_windowClock[FF_WN_windowNext]) > 0.0)
    set FF_WN_windowNext = FF_WN_windowNext + 1
endfunction

// Clears the screen for the scene (`away`) or gives the game its interface back.
function FF_WN_Interface takes boolean away returns nothing
    local integer i = 1
    call BlzHideOriginFrames(away)
    call BlzEnableUIAutoPosition(not away)
    // the pages' panels hang on this frame, because its children may cover the whole width of the screen
    if away then
        call BlzFrameSetSize(BlzGetFrameByName("ConsoleUIBackdrop", 0), 0.0, 0.0001)
    else
        call BlzFrameSetSize(BlzGetFrameByName("ConsoleUIBackdrop", 0), FF_WN_consoleW, FF_WN_consoleH)
    endif
    call BlzFrameSetVisible(BlzGetOriginFrame(ORIGIN_FRAME_UNIT_MSG, 0), not away)
    call BlzFrameSetVisible(BlzGetOriginFrame(ORIGIN_FRAME_TOP_MSG, 0), not away)
    call FF_WN_MoveChat(away)
    call BlzFrameSetVisible(zoom__slider, not away)
    call BlzFrameSetVisible(zoom__lockButton, not away)
    call MultiboardSuppressDisplay(away)
    // nobody commands anything in the game behind the pages
    call EnablePreSelect(not away, not away)
    call EnableDragSelect(not away, not away)
    call EnableSelect(not away, not away)
    set FF_LG_away = away
    call FF_LG_Refresh()
    if away then
        call ExecuteFunc("FF_Settings_HideForEndScreen")
        call ClearSelection()
    else
        call ExecuteFunc("FF_Settings_ShowAfterEndScreen")
    endif
    call FF_WN_FindWindows()
    if away then
        call PauseTimer(FF_WN_windowTimer)
        // the last one first: hiding one moves those after it
        set i = FF_WN_TIMERS
        loop
            exitwhen i == 0
            call TimerDialogDisplay(FF_WN_window[i], false)
            set i = i - 1
        endloop
    else
        set FF_WN_windowNext = 1
        call TimerStart(FF_WN_windowTimer, 0.1, true, function FF_WN_ShowWindow)
    endif
endfunction

// Notes what the running game gets back after the scene.
function FF_WN_Remember takes nothing returns nothing
    local integer i = 1
    // a scene right after the last one: the windows still to come back count as shown
    loop
        exitwhen FF_WN_windowNext == 0 or FF_WN_windowNext > FF_WN_TIMERS
        call FF_WN_ShowWindow()
    endloop
    loop
        exitwhen i > FF_WN_TIMERS
        set FF_WN_window[i] = null
        set i = i + 1
    endloop
    call FF_WN_FindWindows()
    set FF_WN_consoleW = BlzFrameGetWidth(BlzGetFrameByName("ConsoleUIBackdrop", 0))
    set FF_WN_consoleH = BlzFrameGetHeight(BlzGetFrameByName("ConsoleUIBackdrop", 0))
    set FF_WN_bound[1] = GetCameraBoundMinX() - GetCameraMargin(CAMERA_MARGIN_LEFT)
    set FF_WN_bound[2] = GetCameraBoundMinY() - GetCameraMargin(CAMERA_MARGIN_BOTTOM)
    set FF_WN_bound[3] = GetCameraBoundMaxX() + GetCameraMargin(CAMERA_MARGIN_RIGHT)
    set FF_WN_bound[4] = GetCameraBoundMaxY() + GetCameraMargin(CAMERA_MARGIN_TOP)
    set FF_WN_eyeX = GetCameraTargetPositionX()
    set FF_WN_eyeY = GetCameraTargetPositionY()
    set FF_WN_zoom = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
    set FF_WN_hour = GetFloatGameState(GAME_STATE_TIME_OF_DAY)
    set FF_WN_fog = IsFogEnabled()
    set FF_WN_mask = IsFogMaskEnabled()
endfunction

function FF_WN_Bounds takes real minX, real minY, real maxX, real maxY returns nothing
    call SetCameraBounds(minX, minY, minX, maxY, maxX, maxY, maxX, minY)
endfunction

//===========================================================================
// The scene
//===========================================================================
// The camera starts close to the heroes and draws back until the army and the fallen are in the picture; the heroes
// stay the largest.
function FF_WN_Camera takes nothing returns nothing
    local real t = FF_WN_Ease(0.0, 3.2)
    call SetCameraField(CAMERA_FIELD_ZOFFSET, 85.0 + (FF_WN_eyeHigh - 85.0) * t, 0.0)
    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 640.0 + (FF_WN_eyeFar - 640.0) * t, 0.0)
    call SetCameraField(CAMERA_FIELD_ANGLE_OF_ATTACK, 354.0 + (FF_WN_eyeAngle - 354.0) * t, 0.0)
    call SetCameraField(CAMERA_FIELD_ROTATION, 0.0, 0.0)
    call SetCameraField(CAMERA_FIELD_FIELD_OF_VIEW, 52.0, 0.0)
    call SetCameraField(CAMERA_FIELD_FARZ, 9000.0, 0.0)
    call PanCameraToTimed(FF_WN_X + 30.0, FF_WN_Y, 0.0)
endfunction

// Lifts the hill out of the ground; it takes the winners along as soon as it reaches their feet.
function FF_WN_Lift takes nothing returns nothing
    local real below = FF_WN_RISE * (1.0 - FF_WN_Ease(0.3, 0.8))
    local integer i = 0
    if below < FF_WN_RISE then
        call BlzSetSpecialEffectZ(FF_WN_hill, FF_WN_GROUND - below)
    endif
    loop
        exitwhen i >= FF_WN_count
        call SetUnitFlyHeight(FF_WN_hero[i], RMaxBJ(0.0, FF_WN_heroHigh[i] - below), 0.0)
        set i = i + 1
    endloop
endfunction

// Shows every piece of treasure in the size it has at this time.
function FF_WN_Grow takes nothing returns nothing
    local integer i = 0
    local real t
    loop
        exitwhen i >= FF_WN_props
        set t = FF_WN_Ease(FF_WN_propAt[i], 0.5)
        if t > 0.0 then
            call BlzSetSpecialEffectZ(FF_WN_prop[i], FF_WN_GROUND + FF_WN_propHigh[i])
            call BlzSetSpecialEffectScale(FF_WN_prop[i], FF_WN_propScale[i] * t)
        endif
        set i = i + 1
    endloop
endfunction

// Coins fly up on both sides.
function FF_WN_Coins takes real dx, real dy returns nothing
    call DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Other\\Transmute\\PileofGold.mdl", FF_WN_X + dx, FF_WN_Y + dy))
    call DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Other\\Transmute\\PileofGold.mdl", FF_WN_X + dx, FF_WN_Y - dy))
endfunction

function FF_WN_Cheer takes nothing returns nothing
    call SetUnitAnimation(GetEnumUnit(), "stand victory")
    call QueueUnitAnimation(GetEnumUnit(), "stand")
endfunction

function FF_WN_CheerHeroes takes nothing returns nothing
    local integer i = 0
    loop
        exitwhen i >= FF_WN_count
        call SetUnitAnimation(FF_WN_hero[i], "stand victory")
        call QueueUnitAnimation(FF_WN_hero[i], "stand")
        set i = i + 1
    endloop
endfunction

// Runs the scene, 50 times a second.
function FF_WN_Tick takes nothing returns nothing
    set FF_WN_clock = FF_WN_clock + FF_WN_STEP
    set FF_WN_ticks = FF_WN_ticks + 1
    if FF_WN_watching then
        call FF_WN_Camera()
    endif
    if FF_WN_clock < 1.5 then
        call FF_WN_Lift()
    endif
    if FF_WN_clock < 4.0 then
        call FF_WN_Grow()
        call FF_WN_ShowWords()
    endif
    if FF_WN_Reaches(1.1) then
        call FF_WN_CheerHeroes()
    elseif FF_WN_Reaches(1.4) then
        call FF_WN_Coins(-120.0, 460.0)
    elseif FF_WN_Reaches(1.8) then
        call FF_WN_Coins(40.0, 640.0)
    endif
    if ModuloInteger(FF_WN_ticks, 315) == 135 then
        call ForGroup(FF_WN_army, function FF_WN_Cheer)
        call FF_WN_CheerHeroes()
    endif
endfunction

// Lets the beaten heroes fall, FF_WN_FALL seconds before the rest: their death's smoke has to be gone when the screen
// lights up. The game plays it only in front of the camera.
function FF_WN_Fell takes nothing returns nothing
    set FF_WN_clock = 0.0
    if FF_WN_watching then
        call FF_WN_Camera()
    endif
    call FF_WN_PlaceFallen()
endfunction

// Builds the rest of the scene; the screen is black meanwhile.
function FF_WN_Open takes nothing returns nothing
    set FF_WN_props = 0
    call FF_WN_PlaceHeroes()
    call FF_WN_GatherArmy()
    call FF_WN_PlaceArmy()
    call FF_WN_PlaceTreasure()
    call FF_WN_PlaceKeepsakes()
    set FF_WN_clock = 0.0
    set FF_WN_ticks = 0
    call TimerStart(FF_WN_timer, FF_WN_STEP, true, function FF_WN_Tick)
endfunction

// Stops the scene. FF_WN_TakeAway then removes it piece by piece.
function FF_WN_Stop takes nothing returns nothing
    call PauseTimer(FF_WN_timer)
    set FF_WN_clock = -1.0
    call GroupClear(FF_WN_army)
    call GroupClear(FF_WN_fallen)
endfunction

// Removes the next few pieces of the stopped scene; returns whether nothing is left. Everything at once, right after it
// was on the screen, can crash the game.
function FF_WN_TakeAway takes nothing returns boolean
    local integer i = 0
    local unit u
    loop
        exitwhen i >= 3
        set u = FirstOfGroup(FF_WN_cast)
        exitwhen u == null
        call GroupRemoveUnit(FF_WN_cast, u)
        call RemoveUnit(u)
        set i = i + 1
    endloop
    if i > 0 then
        set u = null
        return false
    endif
    loop
        exitwhen i > 5
        if FF_WN_halo[i] != null then
            call DestroyEffect(FF_WN_halo[i])
            set FF_WN_halo[i] = null
        endif
        set i = i + 1
    endloop
    if FF_WN_props > 0 then
        set FF_WN_props = FF_WN_props - 1
        call FF_WN_Remove(FF_WN_prop[FF_WN_props])
        return false
    endif
    if FF_WN_hill != null then
        call FF_WN_Remove(FF_WN_hill)
        set FF_WN_hill = null
    endif
    return true
endfunction

function FF_WN_ShowOther takes nothing returns nothing
    if FF_UnitAlive(GetEnumUnit()) then
        call ShowUnit(GetEnumUnit(), true)
    endif
endfunction

// Sets the light and the camera's room for the scenes, and clears the screen and the map.
function FF_WN_Enter takes nothing returns nothing
    call FF_WN_Remember()
    call FF_WN_Interface(true)
    call FF_WN_Bounds(-4000.0, -4000.0, 4000.0, 4000.0)
    call FogMaskEnable(false)
    call FogEnable(false)
    call SetTimeOfDay(12.0)
    call SuspendTimeOfDay(true)
    call SetTerrainFogEx(0, 2500.0, 6000.0, 1.0, 6.0 / 255.0, 10.0 / 255.0, 16.0 / 255.0)
endfunction

// Gives the running game back to the players.
function FF_WN_GiveBack takes nothing returns nothing
    call ForGroup(FF_WN_hidden, function FF_WN_ShowOther)
    call GroupClear(FF_WN_hidden)
    call FF_WN_Bounds(FF_WN_bound[1], FF_WN_bound[2], FF_WN_bound[3], FF_WN_bound[4])
    call ResetTerrainFog()
    call SetTimeOfDay(FF_WN_hour)
    call SuspendTimeOfDay(false)
    call FogEnable(FF_WN_fog)
    call FogMaskEnable(FF_WN_mask)
    call FF_WN_Interface(false)
    call ResetToGameCamera(0.0)
    if FF_WN_zoom != bj_CAMERA_DEFAULT_DISTANCE then
        call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, FF_WN_zoom, 0.0)
        call zoom__ApplyFog(R2I(FF_WN_zoom))
    endif
    call PanCameraToTimed(FF_WN_eyeX, FF_WN_eyeY, 0.0)
endfunction

// Whether somebody in a slot's team really got further than footmen.
function FF_WN_TeamTeched takes integer slot returns boolean
    local integer i = (slot - 1) / 3 * 3 + 1
    local integer last = i + 2
    loop
        exitwhen i > last
        if FF_WN_troop[i] != 0 and not FF_WN_troopSampled[i] then
            return true
        endif
        set i = i + 1
    endloop
    return false
endfunction

// Gives a place without a hero a sample hero, so that the scene can be tried with few players. It gets a sample troop only
// in a team without real ones.
function FF_WN_Sample takes integer slot, integer heroId, integer troop returns nothing
    if FF_WN_heroId[slot] == 0 then
        set FF_WN_heroId[slot] = heroId
        if FF_WN_troop[slot] == 0 and not FF_WN_TeamTeched(slot) then
            set FF_WN_troop[slot] = troop
            set FF_WN_troopSampled[slot] = true
        endif
        set FF_WN_heroSampled[slot] = true
    endif
endfunction

// Forgets the sample heroes and troops.
function FF_WN_DropSamples takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 12
        if FF_WN_heroSampled[slot] then
            set FF_WN_heroId[slot] = 0
            set FF_WN_heroSampled[slot] = false
        endif
        if FF_WN_troopSampled[slot] then
            set FF_WN_troop[slot] = 0
            set FF_WN_troopSampled[slot] = false
        endif
        set slot = slot + 1
    endloop
endfunction

// Gives everybody without a hero a sample one (debug mode).
function FF_WN_Samples takes nothing returns nothing
    call FF_WN_Sample(1, 'H02C', 6)
    call FF_WN_Sample(2, 'O004', 7)
    call FF_WN_Sample(3, 'O01B', 4)
    call FF_WN_Sample(4, 'U002', 9)
    call FF_WN_Sample(5, 'N01C', 14)
    call FF_WN_Sample(6, 'H04T', 6)
    call FF_WN_Sample(7, 'H005', 1)
    call FF_WN_Sample(8, 'H00A', 7)
    call FF_WN_Sample(9, 'O00O', 4)
    call FF_WN_Sample(10, 'O00T', 16)
    call FF_WN_Sample(11, 'H04U', 15)
    call FF_WN_Sample(12, 'E00Z', 18)
endfunction

// Called from FF_ES_Init (49e-endshow.j).
function FF_WN_Init takes nothing returns nothing
    local trigger t = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_SUMMON)
    call TriggerAddAction(t, function FF_WN_OnSummon)
    set FF_WN_cast = CreateGroup()
    set FF_WN_army = CreateGroup()
    set FF_WN_fallen = CreateGroup()
    set FF_WN_windowTimer = CreateTimer()
    set FF_WN_hidden = CreateGroup()
    set FF_WN_timer = CreateTimer()
    call TimerStart(CreateTimer(), 5.0, true, function FF_WN_Track)
    set t = null
endfunction
