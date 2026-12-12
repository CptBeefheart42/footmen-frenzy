// e2e scenario "hero_taverns" (799X, Single Draft): every one of the 12 seats can buy in both of its team's taverns, with
// the game's own purchase rules (a shop sells only to a player whose unit stands within its reach).
//   1. One row per seat: where its hero-selection wisp stands, and how far from its Hero and its Carry Tavern.
//   2. Every seat buys a Footman in both taverns: the picking code ignores it and the scenario removes it, so only the
//      shop's reach decides. Control: seat 4 orders in team 1's taverns, out of its reach.
//   3. Every seat buys a real hero: each team's second player a Carry, the other two from the Hero Tavern.

globals
    constant integer FF_E2E_HT_GOODS = 'hfoo'
    integer FF_E2E_htStep = 0
    boolean array FF_E2E_htSold
endglobals

// The shop of step `step`: the Hero Tavern (even) or the Carry Tavern (odd) of team `team`.
function FF_E2E_HtShop takes integer team, integer step returns unit
    if ModuloInteger(step, 2) == 0 then
        return Tavern_HeroShop[team]
    endif
    return Tavern_CarryShop[team]
endfunction

// A tavern sold the test goods: remembers which seat bought in which tavern (index seat*2, + 1 for the Carry Tavern).
function FF_E2E_HtOnSell takes nothing returns nothing
    local integer seat = GetConvertedPlayerId(GetOwningPlayer(GetSoldUnit()))
    if GetUnitTypeId(GetSoldUnit()) != FF_E2E_HT_GOODS then
        return
    endif
    call RemoveUnit(GetSoldUnit())
    if GetUnitTypeId(GetSellingUnit()) == Tavern_HERO_TAVERN then
        set FF_E2E_htSold[seat*2] = true
    elseif GetUnitTypeId(GetSellingUnit()) == Tavern_CARRY_TAVERN then
        set FF_E2E_htSold[seat*2 + 1] = true
    endif
endfunction

// The distance of seat `seat`'s wisp to `shop`, as text.
function FF_E2E_HtDistance takes integer seat, unit shop returns string
    local real dx = GetUnitX(Tavern_Wisp[seat]) - GetUnitX(shop)
    local real dy = GetUnitY(Tavern_Wisp[seat]) - GetUnitY(shop)
    return FF_E2E_R2S(SquareRoot(dx*dx + dy*dy))
endfunction

function FF_E2E_HtWispRows takes nothing returns nothing
    local integer seat = 1
    local integer team
    loop
        exitwhen seat > 12
        set team = udg_teamnumber[seat]
        call FF_E2E_Row("wisp" + I2S(seat) + ",team=" + I2S(team) + ",has=" + FF_E2E_Bool(Tavern_Wisp[seat] != null) + ",x=" + FF_E2E_R2S(GetUnitX(Tavern_Wisp[seat])) + ",y=" + FF_E2E_R2S(GetUnitY(Tavern_Wisp[seat])) + ",hero=" + FF_E2E_HtDistance(seat, Tavern_HeroShop[team]) + ",carry=" + FF_E2E_HtDistance(seat, Tavern_CarryShop[team]))
        set seat = seat + 1
    endloop
endfunction

function FF_E2E_HtFinish takes nothing returns nothing
    local integer seat = 1
    loop
        exitwhen seat > 12
        call FF_E2E_Row("pick" + I2S(seat) + ",has=" + FF_E2E_Bool(udg_herO[seat] != null) + ",hero=" + FF_us_Id2S(GetUnitTypeId(udg_herO[seat])) + ",carry=" + FF_E2E_Bool(udg_herO[seat] != null and HeroPick_IsCarry(GetUnitTypeId(udg_herO[seat]))))
        set seat = seat + 1
    endloop
    call FF_E2E_Done()
endfunction

// A hero team `team` may pick now: a Carry, or one without a team limit.
function FF_E2E_HtHeroFor takes integer team, boolean carry returns integer
    local integer i = 1
    local integer id
    loop
        exitwhen i > HeroPick_PoolSize[team]
        set id = HeroPick_PoolHero(team, i)
        if HeroPick_Available(team, id) and ((carry and HeroPick_IsCarry(id)) or (not carry and HeroPick_KindOf(id) == HeroPick_KIND_NONE)) then
            return id
        endif
        set i = i + 1
    endloop
    return 0
endfunction

// Seat `FF_E2E_htStep` buys its hero, one seat each half second. One row per order: what was ordered, and whether the
// tavern took the order.
function FF_E2E_HtBuyHero takes nothing returns nothing
    local integer team
    local integer id
    local boolean carry
    local unit shop
    set FF_E2E_htStep = FF_E2E_htStep + 1
    if FF_E2E_htStep > 12 then
        call FF_E2E_After(2.0, function FF_E2E_HtFinish)
        return
    endif
    set team = udg_teamnumber[FF_E2E_htStep]
    set carry = ModuloInteger(FF_E2E_htStep, 3) == 2
    set id = FF_E2E_HtHeroFor(team, carry)
    if carry then
        set shop = Tavern_CarryShop[team]
    else
        set shop = Tavern_HeroShop[team]
    endif
    call FF_E2E_Row("order" + I2S(FF_E2E_htStep) + ",id=" + FF_us_Id2S(id) + ",category=" + I2S(HeroPick_Category(id)) + ",taken=" + FF_E2E_Bool(IssueNeutralImmediateOrderById(Player(FF_E2E_htStep - 1), shop, id)))
    call FF_E2E_After(0.5, function FF_E2E_HtBuyHero)
    set shop = null
endfunction

// Takes the goods off every tavern's shelf and puts the heroes back on it: the goods lie on a hero's button, and a
// tavern refuses to sell a hero whose button they took.
function FF_E2E_HtClearShelves takes nothing returns nothing
    local integer team = 1
    loop
        exitwhen team > 4
        call RemoveUnitFromStock(Tavern_HeroShop[team], FF_E2E_HT_GOODS)
        call RemoveUnitFromStock(Tavern_CarryShop[team], FF_E2E_HT_GOODS)
        set team = team + 1
    endloop
    call Tavern_RestockAll()
endfunction

function FF_E2E_HtControl takes nothing returns nothing
    call FF_E2E_Row("control,hero=" + FF_E2E_Bool(FF_E2E_htSold[8]) + ",carry=" + FF_E2E_Bool(FF_E2E_htSold[9]))
    call FF_E2E_HtClearShelves()
    set FF_E2E_htStep = 0
    call FF_E2E_After(0.5, function FF_E2E_HtBuyHero)
endfunction

function FF_E2E_HtOrderAbroad takes nothing returns nothing
    set FF_E2E_htSold[8] = false
    set FF_E2E_htSold[9] = false
    call IssueNeutralImmediateOrderById(Player(3), Tavern_HeroShop[1], FF_E2E_HT_GOODS)
    call IssueNeutralImmediateOrderById(Player(3), Tavern_CarryShop[1], FF_E2E_HT_GOODS)
    call FF_E2E_After(1.0, function FF_E2E_HtControl)
endfunction

// Step 2*seat + tavern: the seat orders the goods there, which are put on the shelf a moment before.
function FF_E2E_HtOrder takes nothing returns nothing
    local integer seat = FF_E2E_htStep/2
    call IssueNeutralImmediateOrderById(Player(seat - 1), FF_E2E_HtShop(udg_teamnumber[seat], FF_E2E_htStep), FF_E2E_HT_GOODS)
endfunction

function FF_E2E_HtNextOrder takes nothing returns nothing
    local integer seat = 1
    set FF_E2E_htStep = FF_E2E_htStep + 1
    if FF_E2E_htStep > 25 then
        loop
            exitwhen seat > 12
            call FF_E2E_Row("buy" + I2S(seat) + ",hero=" + FF_E2E_Bool(FF_E2E_htSold[seat*2]) + ",carry=" + FF_E2E_Bool(FF_E2E_htSold[seat*2 + 1]))
            set seat = seat + 1
        endloop
        call AddUnitToStock(Tavern_HeroShop[1], FF_E2E_HT_GOODS, 1, 1)
        call AddUnitToStock(Tavern_CarryShop[1], FF_E2E_HT_GOODS, 1, 1)
        call FF_E2E_After(0.3, function FF_E2E_HtOrderAbroad)
        return
    endif
    call AddUnitToStock(FF_E2E_HtShop(udg_teamnumber[FF_E2E_htStep/2], FF_E2E_htStep), FF_E2E_HT_GOODS, 1, 1)
    call FF_E2E_After(0.3, function FF_E2E_HtOrder)
    call FF_E2E_After(0.8, function FF_E2E_HtNextOrder)
endfunction

function FF_E2E_HtStart takes nothing returns nothing
    local trigger t = CreateTrigger()
    local integer seat = 0
    call TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_SELL)
    call TriggerAddAction(t, function FF_E2E_HtOnSell)
    set t = null
    loop
        exitwhen seat > 11
        call SetPlayerState(Player(seat), PLAYER_STATE_RESOURCE_GOLD, 5000)
        set seat = seat + 1
    endloop
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq wait 1; shot")
    call FF_E2E_HtWispRows()
    set FF_E2E_htStep = 1
    call FF_E2E_HtNextOrder()
endfunction

function FF_E2E_HtWaitTaverns takes nothing returns nothing
    if Tavern_HeroShop[4] == null then
        call FF_E2E_After(1.0, function FF_E2E_HtWaitTaverns)
        return
    endif
    call FF_E2E_Ok()
    call FF_E2E_After(3.0, function FF_E2E_HtStart)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("hero_taverns")
    if Tavern_HeroShop[1] == null then
        set FF_E2E_phase = FF_E2E_phase + 1
        call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " click 0.5 0.542")
    endif
    call FF_E2E_After(1.0, function FF_E2E_HtWaitTaverns)
endfunction
