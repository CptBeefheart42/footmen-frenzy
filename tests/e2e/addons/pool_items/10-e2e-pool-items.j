// e2e scenario "pool_items": verifies in the real WC3 3.0 engine that pooling-allowed Pub games (pub_open_s = 230)
// keep PBI off so allies can freely pass items, combined recipes, and powerups — AND that flipping FFR4NoPool at
// runtime immediately activates PBI and locks pooling.

globals
    unit FF_E2E_piH1 = null
    unit FF_E2E_piH2 = null
    unit FF_E2E_piPack = null
    item FF_E2E_piItem = null
    integer FF_E2E_piXp0 = 0
endglobals

// --- Step 5: runtime toggle (FFR4NoPool = true) ----------------------------------------------------------------

function FF_E2E_PiToggleCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_piH2, FF_E2E_piItem)
    call FF_E2E_Row("pi,step=toggle,pbi=" + FF_E2E_Bool(PBI_Active()) + ",pool=" + FF_E2E_Bool(FFR4_PoolingAllowed()) + ",ud=" + I2S(GetItemUserData(FF_E2E_piItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_piItem)
    call FF_E2E_Done()
endfunction

function FF_E2E_PiToggle takes nothing returns nothing
    set FF_E2E_piItem = UnitAddItemById(FF_E2E_piH1, 'prvt')
    set FFR4NoPool = true
    call FFR4_LockPooling()
    call UnitRemoveItem(FF_E2E_piH1, FF_E2E_piItem)
    call SetItemPosition(FF_E2E_piItem, -2540.0, -300.0)
    call SetUnitPosition(FF_E2E_piH2, -2500.0, -300.0)
    call IssueTargetOrder(FF_E2E_piH2, "smart", FF_E2E_piItem)
    call FF_E2E_After(1.5, function FF_E2E_PiToggleCheck)
endfunction

// --- Step 4: powerup (tgxp) allowed in pooling Pub -------------------------------------------------------------

function FF_E2E_PiPowerupCheck takes nothing returns nothing
    local integer xp1 = GetHeroXP(FF_E2E_piH2)
    call FF_E2E_Row("pi,step=powerup,xp0=" + I2S(FF_E2E_piXp0) + ",xp1=" + I2S(xp1))
    call FF_E2E_After(0.5, function FF_E2E_PiToggle)
endfunction

function FF_E2E_PiPowerup takes nothing returns nothing
    set FF_E2E_piXp0 = GetHeroXP(FF_E2E_piH2)
    set FF_E2E_piItem = CreateItem('tgxp', -2540.0, -300.0)
    call SetUnitPosition(FF_E2E_piH2, -2500.0, -300.0)
    call IssueTargetOrder(FF_E2E_piH2, "smart", FF_E2E_piItem)
    call FF_E2E_After(1.5, function FF_E2E_PiPowerupCheck)
endfunction

// --- Step 3: packhorse recipe combine drop allowed in pooling Pub ----------------------------------------------

function FF_E2E_PiPackCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_piH2, FF_E2E_piItem)
    call FF_E2E_Row("pi,step=packrecipe,ud=" + I2S(GetItemUserData(FF_E2E_piItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_piItem)
    call FF_E2E_After(0.5, function FF_E2E_PiPowerup)
endfunction

function FF_E2E_PiPack takes nothing returns nothing
    call UnitAddItemById(FF_E2E_piPack, 'I00Z')
    call UnitAddItemById(FF_E2E_piPack, 'I001')
    call UnitAddItemById(FF_E2E_piPack, 'prvt')
    call UnitAddItemById(FF_E2E_piPack, 'pmna')
    set FF_E2E_piItem = GetItemOfTypeFromUnitBJ(FF_E2E_piPack, 'I012')
    if FF_E2E_piItem == null then
        call FF_E2E_Row("pi,step=packrecipe,missing=1")
        call FF_E2E_After(0.5, function FF_E2E_PiPowerup)
        return
    endif
    call UnitRemoveItem(FF_E2E_piPack, FF_E2E_piItem)
    call SetItemPosition(FF_E2E_piItem, -2540.0, -300.0)
    call SetUnitPosition(FF_E2E_piH2, -2500.0, -300.0)
    call IssueTargetOrder(FF_E2E_piH2, "smart", FF_E2E_piItem)
    call FF_E2E_After(1.5, function FF_E2E_PiPackCheck)
endfunction

// --- Step 2: hero drop allowed in pooling Pub ------------------------------------------------------------------

function FF_E2E_PiHeroCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_piH2, FF_E2E_piItem)
    call FF_E2E_Row("pi,step=herodrop,ud=" + I2S(GetItemUserData(FF_E2E_piItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_piItem)
    call FF_E2E_After(0.5, function FF_E2E_PiPack)
endfunction

function FF_E2E_PiHeroDrop takes nothing returns nothing
    set FF_E2E_piItem = UnitAddItemById(FF_E2E_piH1, 'prvt')
    call UnitRemoveItem(FF_E2E_piH1, FF_E2E_piItem)
    call SetItemPosition(FF_E2E_piItem, -2540.0, -300.0)
    call SetUnitPosition(FF_E2E_piH2, -2500.0, -300.0)
    call IssueTargetOrder(FF_E2E_piH2, "smart", FF_E2E_piItem)
    call FF_E2E_After(1.5, function FF_E2E_PiHeroCheck)
endfunction

function FF_E2E_PiStart takes nothing returns nothing
    call FF_E2E_Ok()
    call FF_E2E_Row("pi,step=state,pbi=" + FF_E2E_Bool(PBI_Active()))
    set FF_E2E_piH2 = CreateUnit(Player(1), 'H005', -2500.0, -300.0, 0.0)
    set FF_E2E_piPack = CreateUnit(Player(0), 'hrdh', -2650.0, -300.0, 0.0)
    call FF_E2E_After(0.5, function FF_E2E_PiHeroDrop)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("pool_items")
    call FF_E2E_Active()
    set FF_E2E_piH1 = CreateUnit(Player(0), 'H005', -2600.0, -300.0, 0.0)
    call FF_E2E_After(3.0, function FF_E2E_PiStart)
endfunction
