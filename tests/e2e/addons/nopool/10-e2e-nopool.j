// e2e scenario "nopool": verifies in the real WC3 3.0 engine that Pub no-pool (pooling.pub_open_s = -1) blocks
// pooling and all item-sharing bypasses (hero drop, packhorse recipe combine, packhorse buying stel/tkno/tgxp,
// ground powerup manh, full-inventory shop purchase, charge-stacking consumable, and overflow random boots).

globals
    unit FF_E2E_npH1 = null
    unit FF_E2E_npH2 = null
    unit FF_E2E_npPack = null
    unit FF_E2E_npShop = null
    item FF_E2E_npItem = null
    item FF_E2E_npItem2 = null
    item FF_E2E_npSold = null
    item FF_E2E_npFound = null
    integer FF_E2E_npWantId = 0
    integer FF_E2E_npStat0 = 0
    trigger FF_E2E_npSellTrig = null
    code FF_E2E_npAfterBuy = null
    string FF_E2E_npBuyTap = null
    integer FF_E2E_npWaited = 0
endglobals

function FF_E2E_NpOnSell takes nothing returns nothing
    set FF_E2E_npSold = GetSoldItem()
endfunction

function FF_E2E_NpFindCb takes nothing returns nothing
    local item it = GetEnumItem()
    if FF_E2E_npFound == null and GetItemTypeId(it) == FF_E2E_npWantId and not IsItemOwned(it) then
        set FF_E2E_npFound = it
    endif
    set it = null
endfunction

function FF_E2E_NpFindGround takes real x, real y, integer id returns item
    local rect r = Rect(x - 600.0, y - 600.0, x + 600.0, y + 600.0)
    set FF_E2E_npFound = null
    set FF_E2E_npWantId = id
    call EnumItemsInRect(r, null, function FF_E2E_NpFindCb)
    call RemoveRect(r)
    set r = null
    return FF_E2E_npFound
endfunction

function FF_E2E_NpClearInv takes unit u returns nothing
    local integer s = 0
    local item it
    loop
        exitwhen s >= 6
        set it = UnitItemInSlot(u, s)
        if it != null then
            call RemoveItem(it)
        endif
        set s = s + 1
    endloop
    set it = null
endfunction

function FF_E2E_NpFillInv takes unit u returns nothing
    call FF_E2E_NpClearInv(u)
    call UnitAddItemById(u, 'prvt')
    call UnitAddItemById(u, 'pmna')
    call UnitAddItemById(u, 'rlif')
    call UnitAddItemById(u, 'rwiz')
    call UnitAddItemById(u, 'rde3')
    call UnitAddItemById(u, 'evtl')
endfunction

function FF_E2E_NpBuyWait takes nothing returns nothing
    if FF_E2E_npSold != null or FF_E2E_npWaited >= 24 then
        call FF_E2E_After(0.5, FF_E2E_npAfterBuy)
        return
    endif
    set FF_E2E_npWaited = FF_E2E_npWaited + 1
    call FF_E2E_After(0.5, function FF_E2E_NpBuyWait)
endfunction

function FF_E2E_NpBuyPress takes nothing returns nothing
    set FF_E2E_npWaited = 0
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq tap " + FF_E2E_npBuyTap)
    call FF_E2E_After(0.5, function FF_E2E_NpBuyWait)
endfunction

// Selects `shop` for Player(0) with `buyer` right next to it (and other test units moved away) and clicks `tap`.
function FF_E2E_NpBuyTap takes unit buyer, unit shop, string tap, code next returns nothing
    set FF_E2E_npSold = null
    set FF_E2E_npBuyTap = tap
    set FF_E2E_npAfterBuy = next
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    call SetUnitPosition(FF_E2E_npH1, -3500.0, -3500.0)
    call SetUnitPosition(FF_E2E_npH2, -3500.0, -3400.0)
    call SetUnitPosition(FF_E2E_npPack, -3500.0, -3300.0)
    call SetUnitPosition(buyer, GetUnitX(shop) + 120.0, GetUnitY(shop))
    call SetUnitInvulnerable(buyer, false)
    if GetLocalPlayer() == Player(0) then
        call ClearSelection()
        call SelectUnit(shop, true)
    endif
    call FF_E2E_After(1.0, function FF_E2E_NpBuyPress)
endfunction

// --- Step 8: overflow random boots -----------------------------------------------------------------------------

function FF_E2E_NpBootsCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call FF_E2E_Row("np,step=boots,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_npItem)
    call FF_E2E_NpClearInv(FF_E2E_npH1)
    call FF_E2E_Done()
endfunction

function FF_E2E_NpBoots takes nothing returns nothing
    call FF_E2E_NpFillInv(FF_E2E_npH1)
    call SetUnitPosition(FF_E2E_npH1, -2600.0, -300.0)
    call SetUnitPosition(FF_E2E_npH2, -2520.0, -300.0)
    call FF_GiveRandomBoots(FF_E2E_npH1)
    set FF_E2E_npItem = FF_E2E_NpFindGround(-2600.0, -300.0, 'bspd')
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=boots,missing=1")
        call FF_E2E_Done()
        return
    endif
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpBootsCheck)
endfunction

// --- Step 7: charge-stacking consumable (hslv) -----------------------------------------------------------------

function FF_E2E_NpStackCheck takes nothing returns nothing
    local integer ch = GetItemCharges(FF_E2E_npItem2)
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call FF_E2E_Row("np,step=stack,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",ch0=" + I2S(FF_E2E_npStat0) + ",ch1=" + I2S(ch) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_npItem)
    call RemoveItem(FF_E2E_npItem2)
    call FF_E2E_After(0.5, function FF_E2E_NpBoots)
endfunction

function FF_E2E_NpStack takes nothing returns nothing
    call FF_E2E_NpClearInv(FF_E2E_npH1)
    call FF_E2E_NpClearInv(FF_E2E_npH2)
    call SetUnitPosition(FF_E2E_npH1, -2600.0, -300.0)
    call SetUnitPosition(FF_E2E_npH2, -2520.0, -300.0)
    set FF_E2E_npItem2 = UnitAddItemById(FF_E2E_npH2, 'hslv')
    call SetItemCharges(FF_E2E_npItem2, 1)
    set FF_E2E_npStat0 = GetItemCharges(FF_E2E_npItem2)
    set FF_E2E_npItem = UnitAddItemById(FF_E2E_npH1, 'hslv')
    call SetItemCharges(FF_E2E_npItem, 3)
    call UnitRemoveItem(FF_E2E_npH1, FF_E2E_npItem)
    call SetItemPosition(FF_E2E_npItem, -2540.0, -300.0)
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpStackCheck)
endfunction

// --- Step 6: full-inventory shop purchase (real weapons shop gg_unit_n01B_0055, Q key) -------------------------

function FF_E2E_NpFullInvCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call FF_E2E_Row("np,step=fullinv,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_npItem)
    call FF_E2E_After(0.5, function FF_E2E_NpStack)
endfunction

function FF_E2E_NpFullInvAfter takes nothing returns nothing
    set FF_E2E_npItem = FF_E2E_npSold
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=fullinv,sold=0")
        call FF_E2E_After(0.5, function FF_E2E_NpStack)
        return
    endif
    call SetUnitPosition(FF_E2E_npH2, GetItemX(FF_E2E_npItem) + 60.0, GetItemY(FF_E2E_npItem))
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpFullInvCheck)
endfunction

function FF_E2E_NpFullInv takes nothing returns nothing
    call FF_E2E_NpFillInv(FF_E2E_npH1)
    call FF_E2E_NpBuyTap(FF_E2E_npH1, gg_unit_n01B_0055, "0.7799 0.8108", function FF_E2E_NpFullInvAfter)
endfunction

// --- Step 5: ground PowerUp (manh) -----------------------------------------------------------------------------

function FF_E2E_NpPowerupCheck takes nothing returns nothing
    local integer hp1 = R2I(GetUnitState(FF_E2E_npH2, UNIT_STATE_MAX_LIFE))
    call FF_E2E_Row("np,step=powerup,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",hp0=" + I2S(FF_E2E_npStat0) + ",hp1=" + I2S(hp1))
    call RemoveItem(FF_E2E_npItem)
    call FF_E2E_After(0.5, function FF_E2E_NpFullInv)
endfunction

function FF_E2E_NpPowerup takes nothing returns nothing
    call SetUnitPosition(FF_E2E_npH2, -2520.0, -300.0)
    set FF_E2E_npStat0 = R2I(GetUnitState(FF_E2E_npH2, UNIT_STATE_MAX_LIFE))
    set FF_E2E_npItem = CreateItem('manh', -2550.0, -300.0)
    call PBI_BindOwner(Player(0), FF_E2E_npItem)
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpPowerupCheck)
endfunction

// --- Step 4: packhorse buying stel, tkno, tgxp at a real shop (Q key) ------------------------------------------

function FF_E2E_NpPackTgxpCheck takes nothing returns nothing
    local integer xp1 = GetHeroXP(FF_E2E_npH2)
    call FF_E2E_Row("np,step=pack_tgxp,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",xp0=" + I2S(FF_E2E_npStat0) + ",xp1=" + I2S(xp1))
    call RemoveItem(FF_E2E_npItem)
    call RemoveUnit(FF_E2E_npShop)
    call FF_E2E_After(0.5, function FF_E2E_NpPowerup)
endfunction

function FF_E2E_NpPackTgxpAfter takes nothing returns nothing
    set FF_E2E_npItem = FF_E2E_NpFindGround(GetUnitX(FF_E2E_npPack), GetUnitY(FF_E2E_npPack), 'tgxp')
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=pack_tgxp,missing=1")
        call RemoveUnit(FF_E2E_npShop)
        call FF_E2E_After(0.5, function FF_E2E_NpPowerup)
        return
    endif
    set FF_E2E_npStat0 = GetHeroXP(FF_E2E_npH2)
    call SetUnitPosition(FF_E2E_npH2, GetItemX(FF_E2E_npItem) + 40.0, GetItemY(FF_E2E_npItem))
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpPackTgxpCheck)
endfunction

function FF_E2E_NpPackTknoCheck takes nothing returns nothing
    local integer lvl1 = GetHeroLevel(FF_E2E_npH2)
    call FF_E2E_Row("np,step=pack_tkno,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",lvl0=" + I2S(FF_E2E_npStat0) + ",lvl1=" + I2S(lvl1))
    call RemoveItem(FF_E2E_npItem)
    call RemoveItemFromStock(FF_E2E_npShop, 'tkno')
    call AddItemToStock(FF_E2E_npShop, 'tgxp', 1, 1)
    call FF_E2E_NpBuyTap(FF_E2E_npPack, FF_E2E_npShop, "0.7799 0.8108", function FF_E2E_NpPackTgxpAfter)
endfunction

function FF_E2E_NpPackTknoAfter takes nothing returns nothing
    set FF_E2E_npItem = FF_E2E_NpFindGround(GetUnitX(FF_E2E_npPack), GetUnitY(FF_E2E_npPack), 'tkno')
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=pack_tkno,missing=1")
        call RemoveItemFromStock(FF_E2E_npShop, 'tkno')
        call AddItemToStock(FF_E2E_npShop, 'tgxp', 1, 1)
        call FF_E2E_NpBuyTap(FF_E2E_npPack, FF_E2E_npShop, "0.7799 0.8108", function FF_E2E_NpPackTgxpAfter)
        return
    endif
    set FF_E2E_npStat0 = GetHeroLevel(FF_E2E_npH2)
    call SetUnitPosition(FF_E2E_npH2, GetItemX(FF_E2E_npItem) + 40.0, GetItemY(FF_E2E_npItem))
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpPackTknoCheck)
endfunction

function FF_E2E_NpPackStelCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call FF_E2E_Row("np,step=pack_stel,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",h2=" + FF_E2E_Bool(h2Has))
    call RemoveItem(FF_E2E_npItem)
    call RemoveItemFromStock(FF_E2E_npShop, 'stel')
    call AddItemToStock(FF_E2E_npShop, 'tkno', 1, 1)
    call FF_E2E_NpBuyTap(FF_E2E_npPack, FF_E2E_npShop, "0.7799 0.8108", function FF_E2E_NpPackTknoAfter)
endfunction

function FF_E2E_NpPackStelAfter takes nothing returns nothing
    set FF_E2E_npItem = FF_E2E_NpFindGround(GetUnitX(FF_E2E_npPack), GetUnitY(FF_E2E_npPack), 'stel')
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=pack_stel,missing=1")
        call RemoveItemFromStock(FF_E2E_npShop, 'stel')
        call AddItemToStock(FF_E2E_npShop, 'tkno', 1, 1)
        call FF_E2E_NpBuyTap(FF_E2E_npPack, FF_E2E_npShop, "0.7799 0.8108", function FF_E2E_NpPackTknoAfter)
        return
    endif
    call SetUnitPosition(FF_E2E_npH2, GetItemX(FF_E2E_npItem) + 40.0, GetItemY(FF_E2E_npItem))
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpPackStelCheck)
endfunction

function FF_E2E_NpPackBuy takes nothing returns nothing
    set FF_E2E_npShop = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), 'n02B', -2200.0, -300.0, 270.0)
    call UnitRemoveAbility(FF_E2E_npShop, 'Aneu')
    call UnitAddAbility(FF_E2E_npShop, 'Asid')
    call UnitAddAbility(FF_E2E_npShop, 'A021')
    call AddItemToStock(FF_E2E_npShop, 'stel', 1, 1)
    call FF_E2E_NpBuyTap(FF_E2E_npPack, FF_E2E_npShop, "0.9379 0.8095", function FF_E2E_NpPackStelAfter)
endfunction

// --- Step 3: packhorse recipe combine laundering ---------------------------------------------------------------

function FF_E2E_NpPackRecipeCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    local boolean h2Force
    local boolean h1Has
    call UnitAddItem(FF_E2E_npH2, FF_E2E_npItem)
    set h2Force = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call UnitAddItem(FF_E2E_npH1, FF_E2E_npItem)
    set h1Has = UnitHasItem(FF_E2E_npH1, FF_E2E_npItem)
    call FF_E2E_Row("np,step=packrecipe,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",h2=" + FF_E2E_Bool(h2Has) + ",h2force=" + FF_E2E_Bool(h2Force) + ",h1=" + FF_E2E_Bool(h1Has))
    call RemoveItem(FF_E2E_npItem)
    call FF_E2E_After(0.5, function FF_E2E_NpPackBuy)
endfunction

function FF_E2E_NpPackRecipe takes nothing returns nothing
    call FF_E2E_NpClearInv(FF_E2E_npPack)
    call UnitAddItemById(FF_E2E_npPack, 'I00Z')
    call UnitAddItemById(FF_E2E_npPack, 'I001')
    call UnitAddItemById(FF_E2E_npPack, 'prvt')
    call UnitAddItemById(FF_E2E_npPack, 'pmna')
    set FF_E2E_npItem = GetItemOfTypeFromUnitBJ(FF_E2E_npPack, 'I012')
    if FF_E2E_npItem == null then
        call FF_E2E_Row("np,step=packrecipe,missing=1")
        call FF_E2E_After(0.5, function FF_E2E_NpPackBuy)
        return
    endif
    call UnitRemoveItem(FF_E2E_npPack, FF_E2E_npItem)
    call SetItemPosition(FF_E2E_npItem, -2540.0, -300.0)
    call SetUnitPosition(FF_E2E_npH2, -2500.0, -300.0)
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpPackRecipeCheck)
endfunction

// --- Step 2: hero drop & ally pickup ---------------------------------------------------------------------------

function FF_E2E_NpHeroDropCheck takes nothing returns nothing
    local boolean h2Has = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    local boolean h2Force
    local boolean h1Has
    call UnitAddItem(FF_E2E_npH2, FF_E2E_npItem)
    set h2Force = UnitHasItem(FF_E2E_npH2, FF_E2E_npItem)
    call UnitAddItem(FF_E2E_npH1, FF_E2E_npItem)
    set h1Has = UnitHasItem(FF_E2E_npH1, FF_E2E_npItem)
    call FF_E2E_Row("np,step=herodrop,ud=" + I2S(GetItemUserData(FF_E2E_npItem)) + ",h2=" + FF_E2E_Bool(h2Has) + ",h2force=" + FF_E2E_Bool(h2Force) + ",h1=" + FF_E2E_Bool(h1Has))
    call RemoveItem(FF_E2E_npItem)
    call FF_E2E_After(0.5, function FF_E2E_NpPackRecipe)
endfunction

function FF_E2E_NpStart takes nothing returns nothing
    call FF_E2E_Ok()
    set FF_E2E_npSellTrig = CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(FF_E2E_npSellTrig, EVENT_PLAYER_UNIT_SELL_ITEM)
    call TriggerAddAction(FF_E2E_npSellTrig, function FF_E2E_NpOnSell)
    call FF_E2E_Row("np,step=state,pbi=" + FF_E2E_Bool(PBI_Active()) + ",pool=" + FF_E2E_Bool(FFR4_PoolingAllowed()) + ",locked=" + FF_E2E_Bool(IsMapFlagSet(MAP_LOCK_RESOURCE_TRADING)))
    set FF_E2E_npH2 = CreateUnit(Player(1), 'H005', -2500.0, -300.0, 0.0)
    set FF_E2E_npPack = CreateUnit(Player(0), 'hrdh', -2650.0, -300.0, 0.0)
    set FF_E2E_npItem = UnitAddItemById(FF_E2E_npH1, 'prvt')
    call UnitRemoveItem(FF_E2E_npH1, FF_E2E_npItem)
    call SetItemPosition(FF_E2E_npItem, -2540.0, -300.0)
    call IssueTargetOrder(FF_E2E_npH2, "smart", FF_E2E_npItem)
    call FF_E2E_After(1.5, function FF_E2E_NpHeroDropCheck)
endfunction

// The host's game-type dialog: "Pub Game Default", the first of the main map's four buttons.
function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("nopool")
    call FF_E2E_Active()
    set FF_E2E_npH1 = CreateUnit(Player(0), 'H005', -2600.0, -300.0, 0.0)
    call FF_E2E_After(3.0, function FF_E2E_NpStart)
endfunction
