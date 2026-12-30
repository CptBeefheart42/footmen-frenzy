// e2e scenario "blink_zones": casts real Warcraft III 3.0 Blink (Lv6 allb, 1500 range) and Blink Dagger (desc)
// req: REQ-BLINK-001 REQ-BLINK-002 REQ-BLINK-004
// against real terrain, cliffs, pathing blockers, and enter-rect triggers:
//   1. Sanity: real Blink moves on open playable ground (so blocked blinks cannot pass vacuously).
//   2. Corner shop deathzones (T1..T4): own team blinks in safely; enemies blinking in (with Blink or Blink Dagger)
//      are killed, stripped of Ankh, and do not reincarnate.
//   3. Forbidden areas (TAVERN_AREA, HEROshowroom, EXILE, EXILE_NEW, ShowcaseArea, TOURNAMENT_WINNERS,
//      OUTSIDEBLOCK1..8): casting real Blink from the nearest playable ground must never leave a hero alive inside.

globals
    integer FF_E2E_bzStep = 0
    unit FF_E2E_bzHero = null
    unit FF_E2E_bzReincHero = null
    string FF_E2E_bzName = ""
    rect FF_E2E_bzRect = null
    boolean FF_E2E_bzExpectKill = false
    boolean FF_E2E_bzExpectOwn = false
    boolean FF_E2E_bzIsSanity = false
    real FF_E2E_bzTx = 0.0
    real FF_E2E_bzTy = 0.0
endglobals

function FF_E2E_BzInRect takes unit u, rect r returns boolean
    local real x
    local real y
    if u == null or r == null then
        return false
    endif
    set x = GetUnitX(u)
    set y = GetUnitY(u)
    return x >= GetRectMinX(r) and x <= GetRectMaxX(r) and y >= GetRectMinY(r) and y <= GetRectMaxY(r)
endfunction

function FF_E2E_BzMakeBlinker takes player owner, real x, real y, boolean giveAnkh, boolean giveDagger returns unit
    local unit u
    local integer lvl = 0
    if giveDagger then
        // Escape Dagger ('desc') is forbidden on Blink heroes (ITEM_limits), so use a non-Blink hero.
        set u = CreateUnit(owner, 'H005', x, y, 0.0)
        call SetHeroLevel(u, 18, false)
    else
        set u = CreateUnit(owner, 'E007', x, y, 0.0)
        call SetHeroLevel(u, 18, false)
        loop
            exitwhen lvl >= 6
            call SelectHeroSkill(u, 'A0D5')
            set lvl = lvl + 1
        endloop
    endif
    call SetUnitState(u, UNIT_STATE_MANA, 50000.0)
    if giveAnkh then
        call UnitAddItemById(u, 'ankh')
    endif
    if giveDagger then
        call UnitAddItemById(u, 'desc')
    endif
    return u
endfunction

function FF_E2E_BzNext takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call ExecuteFunc("FF_E2E_BzRun")
endfunction

function FF_E2E_BzFinish takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    // Re-check the Ankh-carrying hero killed in T2 corner after >6s (past WC3's 5s Reincarnation delay).
    call FF_E2E_Row("reinc,alive=" + FF_E2E_Bool(IsUnitAliveBJ(FF_E2E_bzReincHero)) + ",ankh=" + FF_E2E_Bool(UnitHasItemOfTypeBJ(FF_E2E_bzReincHero, 'ankh')))
    call FF_E2E_Done()
endfunction

function FF_E2E_BzCheck takes nothing returns nothing
    local unit u = FF_E2E_bzHero
    local real x = GetUnitX(u)
    local real y = GetUnitY(u)
    local boolean alive = IsUnitAliveBJ(u)
    local boolean ankh = UnitHasItemOfTypeBJ(u, 'ankh')
    local boolean inRect = FF_E2E_BzInRect(u, FF_E2E_bzRect)
    local real dist = SquareRoot((x - FF_E2E_bzTx) * (x - FF_E2E_bzTx) + (y - FF_E2E_bzTy) * (y - FF_E2E_bzTy))
    call DestroyTimer(GetExpiredTimer())
    if FF_E2E_bzIsSanity then
        call FF_E2E_Row("sanity,name=" + FF_E2E_bzName + ",lvl=" + I2S(GetUnitAbilityLevel(u, 'A0D5')) + ",alive=" + FF_E2E_Bool(alive) + ",dist=" + I2S(R2I(dist)) + ",x=" + I2S(R2I(x)) + ",y=" + I2S(R2I(y)))
    elseif FF_E2E_bzExpectOwn then
        call FF_E2E_Row("own,name=" + FF_E2E_bzName + ",alive=" + FF_E2E_Bool(alive) + ",in_rect=" + FF_E2E_Bool(inRect) + ",ankh=" + FF_E2E_Bool(ankh) + ",x=" + I2S(R2I(x)) + ",y=" + I2S(R2I(y)))
    elseif FF_E2E_bzExpectKill then
        call FF_E2E_Row("deathzone,name=" + FF_E2E_bzName + ",alive=" + FF_E2E_Bool(alive) + ",ankh=" + FF_E2E_Bool(ankh) + ",in_rect=" + FF_E2E_Bool(inRect) + ",x=" + I2S(R2I(x)) + ",y=" + I2S(R2I(y)))
    else
        call FF_E2E_Row("forbidden,name=" + FF_E2E_bzName + ",alive=" + FF_E2E_Bool(alive) + ",in_rect=" + FF_E2E_Bool(inRect) + ",x=" + I2S(R2I(x)) + ",y=" + I2S(R2I(y)))
    endif
    if FF_E2E_bzName == "t2_enemy" then
        // Keep this dead hero alive in memory for 6s to verify Ankh did not reincarnate it.
        set FF_E2E_bzReincHero = u
    else
        call RemoveUnit(u)
    endif
    set FF_E2E_bzHero = null
    set u = null
    set FF_E2E_bzStep = FF_E2E_bzStep + 1
    call FF_E2E_After(0.2, function FF_E2E_BzNext)
endfunction

function FF_E2E_BzCast takes string name, player owner, real fx, real fy, real tx, real ty, rect checkRect, boolean expectKill, boolean expectOwn, boolean isSanity, boolean useDagger returns nothing
    local item dag = null
    set FF_E2E_bzName = name
    set FF_E2E_bzRect = checkRect
    set FF_E2E_bzExpectKill = expectKill
    set FF_E2E_bzExpectOwn = expectOwn
    set FF_E2E_bzIsSanity = isSanity
    set FF_E2E_bzTx = tx
    set FF_E2E_bzTy = ty
    set FF_E2E_bzHero = FF_E2E_BzMakeBlinker(owner, fx, fy, expectKill or expectOwn, useDagger)
    if useDagger then
        set dag = GetItemOfTypeFromUnitBJ(FF_E2E_bzHero, 'desc')
        call UnitUseItemPoint(FF_E2E_bzHero, dag, tx, ty)
        set dag = null
    else
        call IssuePointOrder(FF_E2E_bzHero, "blink", tx, ty)
    endif
    call FF_E2E_After(1.0, function FF_E2E_BzCheck)
endfunction

function FF_E2E_BzRun takes nothing returns nothing
    local integer s = FF_E2E_bzStep
    // 0: Sanity check — Blink actually works on open playable terrain.
    if s == 0 then
        call FF_E2E_BzCast("open_mid", Player(0), 0.0, -256.0, 600.0, -256.0, null, false, false, true, false)
    // 1: Own team corner shop — Player 0 blinking into T1 corner shop survives and keeps Ankh.
    elseif s == 1 then
        call FF_E2E_BzCast("t1_own", Player(0), -2450.0, 2200.0, -3152.0, 2880.0, gg_rct_T1_SHOP_KILL_1, false, true, false, false)
    // 2..5: All 4 enemy corner shop deathzones via real Blink (with Ankh!).
    elseif s == 2 then
        call FF_E2E_BzCast("t2_enemy", Player(0), 2450.0, 2200.0, 3136.0, 2864.0, gg_rct_T2_SHOP_KILL_1, true, false, false, false)
    elseif s == 3 then
        call FF_E2E_BzCast("t3_enemy", Player(0), 2450.0, -2700.0, 3136.0, -3408.0, gg_rct_T3_SHOP_KILL_1, true, false, false, false)
    elseif s == 4 then
        call FF_E2E_BzCast("t4_enemy", Player(0), -2450.0, -2700.0, -3136.0, -3408.0, gg_rct_T4_SHOP_KILL_1, true, false, false, false)
    elseif s == 5 then
        // Player(4) is Team 2 on both 9v3 and Solo.
        call FF_E2E_BzCast("t1_enemy", Player(4), -2450.0, 2200.0, -3152.0, 2880.0, gg_rct_T1_SHOP_KILL_1, true, false, false, false)
    // 6: Blink Dagger ('desc') into enemy corner deathzone.
    elseif s == 6 then
        call FF_E2E_BzCast("t2_dagger", Player(0), 2450.0, 2200.0, 3136.0, 2864.0, gg_rct_T2_SHOP_KILL_1, true, false, false, true)
    // 7..13: Forbidden interior/off-map areas from nearest playable edges.
    elseif s == 7 then
        call FF_E2E_BzCast("tavern_center", Player(0), -1350.0, -256.0, -2680.0, -256.0, gg_rct_TAVERN_AREA, false, false, false, false)
    elseif s == 8 then
        call FF_E2E_BzCast("tavern_edge", Player(0), -1350.0, -256.0, -2150.0, -256.0, gg_rct_TAVERN_AREA, false, false, false, false)
    elseif s == 9 then
        call FF_E2E_BzCast("showroom_center", Player(0), 1344.0, -256.0, 2672.0, -256.0, gg_rct_HEROshowroom, false, false, false, false)
    elseif s == 10 then
        call FF_E2E_BzCast("showroom_edge", Player(0), 1344.0, -256.0, 2020.0, -256.0, gg_rct_HEROshowroom, false, false, false, false)
    elseif s == 11 then
        call FF_E2E_BzCast("exile", Player(0), 0.0, -1728.0, 0.0, -2650.0, gg_rct_EXILE, false, false, false, false)
    elseif s == 12 then
        call FF_E2E_BzCast("showcase", Player(0), 0.0, -1728.0, 0.0, -2450.0, gg_rct_ShowcaseArea, false, false, false, false)
    elseif s == 13 then
        call FF_E2E_BzCast("exile_new", Player(0), 0.0, 1200.0, -48.0, 1872.0, gg_rct_EXILE_NEW, false, false, false, false)
    elseif s == 14 then
        call FF_E2E_BzCast("tournament", Player(0), 0.0, 1200.0, 0.0, 2560.0, gg_rct_TOURNAMENT_WINNERS, false, false, false, false)
    // 15..22: All 8 outer perimeter OUTSIDEBLOCK rects from each base's playable interior.
    elseif s == 15 then
        call FF_E2E_BzCast("outside1", Player(0), -2800.0, 1792.0, -3696.0, 1792.0, gg_rct_OUTSIDEBLOCK1, false, false, false, false)
    elseif s == 16 then
        call FF_E2E_BzCast("outside2", Player(0), -2064.0, 2600.0, -2064.0, 3440.0, gg_rct_OUTSIDEBLOCK2, false, false, false, false)
    elseif s == 17 then
        call FF_E2E_BzCast("outside3", Player(0), 2048.0, 2600.0, 2048.0, 3456.0, gg_rct_OUTSIDEBLOCK3, false, false, false, false)
    elseif s == 18 then
        call FF_E2E_BzCast("outside4", Player(0), 2800.0, 1776.0, 3744.0, 1776.0, gg_rct_OUTSIDEBLOCK4, false, false, false, false)
    elseif s == 19 then
        call FF_E2E_BzCast("outside5", Player(0), 2800.0, -2320.0, 3744.0, -2320.0, gg_rct_OUTSIDEBLOCK5, false, false, false, false)
    elseif s == 20 then
        call FF_E2E_BzCast("outside6", Player(0), 2048.0, -3100.0, 2048.0, -4000.0, gg_rct_OUTSIDEBLOCK6, false, false, false, false)
    elseif s == 21 then
        call FF_E2E_BzCast("outside7", Player(0), -2032.0, -3100.0, -2032.0, -4000.0, gg_rct_OUTSIDEBLOCK7, false, false, false, false)
    elseif s == 22 then
        call FF_E2E_BzCast("outside8", Player(0), -2800.0, -2320.0, -3776.0, -2320.0, gg_rct_OUTSIDEBLOCK8, false, false, false, false)
    else
        call FF_E2E_After(1.0, function FF_E2E_BzFinish)
    endif
endfunction

function FF_E2E_BzStart takes nothing returns nothing
    call FF_E2E_Ok()
    set FF_E2E_bzStep = 0
    call FF_E2E_After(0.5, function FF_E2E_BzNext)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return FF_E2E_DefaultHostClick()
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("blink_zones")
    call FF_E2E_After(3.0, function FF_E2E_BzStart)
endfunction
