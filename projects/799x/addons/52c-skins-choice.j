// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): which skins a hero wears.
//
// A player chooses skins for all heroes, and a hero can have its own set; then the choice for all does not count for that
// hero at all. The choice for all is an option of the settings (51b-settings-options.j), the own sets come from
// 52d-skins-store.j. Both reach every game, and everything here is the same in all of them, unless it says otherwise.
//
// Anybody can write anything into their files, so every game checks by itself whether the player may wear a skin
// (FF_SK_MayWear).
//
// Trying a skin on: only that player sees it, on their own heroes, for FF_SK_TRY_TIME seconds. All games are told, so
// that each has the same things on the heroes; only the picture differs.
//
// The files that draw a kind of skin ask two things about a unit: FF_SK_LookOf, a number that changes whenever the unit
// has to be dressed anew, and FF_SK_Seen, the skin to draw on this computer.

globals
    constant string FF_SK_TRY_PREFIX = "fftry"
    constant integer FF_SK_TRY_TIME = 30
    constant real FF_SK_TICK = 0.25
    // the heroes' own sets: [FF_SK_Key(slot, hero), kind] -> the skin's number; kind 0 says that there is a set
    hashtable FF_SK_own = null
    // by slot: how many heroes have a set
    integer array FF_SK_ownSets
    // by slot: the skin they try on (0: none) and how many looks it lasts; whether they hide the others' skins
    integer array FF_SK_trying
    integer array FF_SK_tryLeft
    boolean array FF_SK_hides
    // how often somebody has hidden or shown the others' skins; every hero is dressed anew then
    integer FF_SK_turns = 0
    // what the window was told last: by kind * 32 + slot the number worn for all heroes, and debug mode
    integer array FF_SK_told
    boolean FF_SK_toldDebug = false
    // runs on a player's computer when what they wear or try on has changed
    trigger FF_SK_changed = null
endglobals

function FF_SK_Key takes integer slot, integer hero returns integer
    return slot * FF_SK_HEROES + hero
endfunction

// Whether the player has given this hero its own set.
function FF_SK_HasOwn takes integer slot, integer hero returns boolean
    return HaveSavedInteger(FF_SK_own, FF_SK_Key(slot, hero), 0)
endfunction

// The number the player has chosen for a hero, whether they may wear it or not. Hero 0: for all heroes.
function FF_SK_Chosen takes integer slot, integer hero, integer kind returns integer
    if hero > 0 and FF_SK_HasOwn(slot, hero) then
        return LoadInteger(FF_SK_own, FF_SK_Key(slot, hero), kind)
    endif
    return S2I(FF_SO_Of(slot, FF_SK_kindOption[kind]))
endfunction

// The number a hero wears: what the player has chosen when they may wear it, otherwise 0.
function FF_SK_Worn takes integer slot, integer hero, integer kind returns integer
    local integer number = FF_SK_Chosen(slot, hero, kind)
    if FF_SK_MayWear(slot, FF_SK_Find(kind, number)) then
        return number
    endif
    return 0
endfunction

// The number of this kind the player tries on, 0 for none.
function FF_SK_Tried takes integer slot, integer kind returns integer
    if FF_SK_trying[slot] > 0 and FF_SK_kind[FF_SK_trying[slot]] == kind then
        return FF_SK_number[FF_SK_trying[slot]]
    endif
    return 0
endfunction

// Whether any hero of the player can have a skin of this kind on.
function FF_SK_Wears takes integer slot, integer kind returns boolean
    return FF_SK_ownSets[slot] > 0 or FF_SK_Tried(slot, kind) > 0 or FF_SK_Worn(slot, 0, kind) > 0
endfunction

// The slot of the player whose skins a unit wears: its owner, or who it stands for on the winners' hill (49c-winners.j).
function FF_SK_SlotOf takes unit u returns integer
    local integer i = 0
    loop
        exitwhen i >= FF_WN_count
        if FF_WN_hero[i] == u then
            return FF_WN_slot[i]
        endif
        set i = i + 1
    endloop
    return GetPlayerId(GetOwningPlayer(u)) + 1
endfunction

// A number for what a unit has on of this kind, 0 for nothing. Another number means: dress it anew, also for a new owner.
function FF_SK_LookOf takes unit u, integer kind returns integer
    local integer slot = FF_SK_SlotOf(u)
    local integer look = FF_SK_Tried(slot, kind) * FF_SK_NUMBERS + FF_SK_Worn(slot, FF_SK_HeroOf(GetUnitTypeId(u)), kind)
    if look == 0 then
        return 0
    endif
    return look + (FF_SK_turns * 13 + slot) * FF_SK_NUMBERS * FF_SK_NUMBERS
endfunction

// The number of the skin to draw on a unit ON THIS COMPUTER, 0 for none: what its owner tries on is for the owner's eyes,
// and a player may have hidden the others' skins.
function FF_SK_Seen takes unit u, integer kind returns integer
    local integer slot = FF_SK_SlotOf(u)
    local boolean mine = GetLocalPlayer() == Player(slot - 1)
    if mine and FF_SK_Tried(slot, kind) > 0 then
        return FF_SK_Tried(slot, kind)
    elseif not mine and FF_SK_hides[GetPlayerId(GetLocalPlayer()) + 1] then
        return 0
    endif
    return FF_SK_Worn(slot, FF_SK_HeroOf(GetUnitTypeId(u)), kind)
endfunction

// Tells the window on the screen of slot `slot`.
function FF_SK_Tell takes integer slot returns nothing
    if GetLocalPlayer() == Player(slot - 1) then
        call TriggerExecute(FF_SK_changed)
    endif
endfunction

// Takes a hero's own set away: the choice for all counts for it again.
function FF_SK_DropOwn takes integer slot, integer hero returns nothing
    if FF_SK_HasOwn(slot, hero) then
        call FlushChildHashtable(FF_SK_own, FF_SK_Key(slot, hero))
        set FF_SK_ownSets[slot] = FF_SK_ownSets[slot] - 1
    endif
endfunction

// Gives a hero its own set: `numbers` is "<number>|<number>..." in the order of the kinds; a kind that is missing is 0.
function FF_SK_TakeOwn takes integer slot, integer hero, string numbers returns nothing
    local integer kind = 1
    call FF_SK_DropOwn(slot, hero)
    call SaveInteger(FF_SK_own, FF_SK_Key(slot, hero), 0, 1)
    set FF_SK_ownSets[slot] = FF_SK_ownSets[slot] + 1
    loop
        exitwhen kind > FF_SK_kinds
        call SaveInteger(FF_SK_own, FF_SK_Key(slot, hero), kind, S2I(FF_Text_Part(numbers, kind - 1)))
        set kind = kind + 1
    endloop
endfunction

// Starts trying on skin `skin`; 0 ends it.
function FF_SK_Try takes integer slot, integer skin returns nothing
    set FF_SK_trying[slot] = skin
    set FF_SK_tryLeft[slot] = R2I(FF_SK_TRY_TIME / FF_SK_TICK)
    call FF_SK_Tell(slot)
endfunction

// Looks after one player: hiding, the end of trying on, and what the window has to know.
function FF_SK_Look takes integer slot returns nothing
    local integer kind = 1
    local boolean news = FF_DBG_on != FF_SK_toldDebug
    local boolean hide = FF_SO_Of(slot, FF_SO_SKIN_OTHERS) == "off"
    loop
        exitwhen kind > FF_SK_kinds
        if FF_SK_Worn(slot, 0, kind) != FF_SK_told[kind * 32 + slot] then
            set FF_SK_told[kind * 32 + slot] = FF_SK_Worn(slot, 0, kind)
            set news = true
        endif
        set kind = kind + 1
    endloop
    if hide != FF_SK_hides[slot] then
        set FF_SK_hides[slot] = hide
        set FF_SK_turns = ModuloInteger(FF_SK_turns + 1, 1000)
    endif
    if FF_SK_trying[slot] > 0 then
        set FF_SK_tryLeft[slot] = FF_SK_tryLeft[slot] - 1
        if FF_SK_tryLeft[slot] <= 0 then
            call FF_SK_Try(slot, 0)
        endif
    endif
    if news then
        call FF_SK_Tell(slot)
    endif
endfunction

function FF_SK_Tick takes nothing returns nothing
    local integer slot = 1
    loop
        exitwhen slot > 24
        call FF_SK_Look(slot)
        set slot = slot + 1
    endloop
    set FF_SK_toldDebug = FF_DBG_on
endfunction

// Tries skin `skin` on, 0 takes it off; for the player at this computer.
function FF_SK_AskTry takes integer skin returns nothing
    call BlzSendSyncData(FF_SK_TRY_PREFIX, I2S(skin))
endfunction

// Somebody tries a skin on, or takes it off.
function FF_SK_OnTry takes nothing returns nothing
    local integer slot = GetPlayerId(GetTriggerPlayer()) + 1
    local integer skin = S2I(BlzGetTriggerSyncData())
    if skin == 0 or (skin > 0 and skin <= FF_SK_count and FF_SK_Listed(slot, skin)) then
        call FF_SK_Try(slot, skin)
    endif
endfunction

function FF_SK_InitChoice takes nothing returns nothing
    set FF_SK_own = InitHashtable()
    set FF_SK_changed = CreateTrigger()
    call FF_OnMessage(FF_SK_TRY_PREFIX, function FF_SK_OnTry)
    call TimerStart(CreateTimer(), FF_SK_TICK, true, function FF_SK_Tick)
endfunction
