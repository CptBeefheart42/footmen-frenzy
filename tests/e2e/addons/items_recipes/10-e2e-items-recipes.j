// e2e scenario "items_recipes": verifies all 19 item recipes, ITEM_limits (max-1, max-2, hero bans),
// ITEM_combo_limits (rag1/hval/evtl mutual exclusion), and Pack Horse (hrdh) real-shop purchase restrictions
// in real Warcraft III 3.0.
// req: REQ-ITEM-001 REQ-ITEM-002 REQ-ITEM-003 REQ-ITEM-004

globals
    unit FF_E2E_irHero = null
    unit FF_E2E_irHorse = null
    unit FF_E2E_irShop = null
    boolean FF_E2E_irHorseBought = false
    integer FF_E2E_irStep = 0
endglobals

function FF_E2E_IrClear takes unit u returns nothing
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

function FF_E2E_IrCount takes unit u, integer rawId returns integer
    local integer s = 0
    local integer n = 0
    local item it
    loop
        exitwhen s >= 6
        set it = UnitItemInSlot(u, s)
        if it != null and GetItemTypeId(it) == rawId then
            set n = n + 1
        endif
        set s = s + 1
    endloop
    set it = null
    return n
endfunction

function FF_E2E_IrTestRecipe takes string name, integer i1, integer i2, integer i3, integer i4, integer res returns nothing
    local integer okIng = 1
    call FF_E2E_IrClear(FF_E2E_irHero)
    if i1 != 0 then
        call UnitAddItemById(FF_E2E_irHero, i1)
    endif
    if i2 != 0 then
        call UnitAddItemById(FF_E2E_irHero, i2)
    endif
    if i3 != 0 then
        call UnitAddItemById(FF_E2E_irHero, i3)
    endif
    if i4 != 0 then
        call UnitAddItemById(FF_E2E_irHero, i4)
    endif
    if (i1 != 0 and FF_E2E_IrCount(FF_E2E_irHero, i1) != 0) or (i2 != 0 and FF_E2E_IrCount(FF_E2E_irHero, i2) != 0) or (i3 != 0 and FF_E2E_IrCount(FF_E2E_irHero, i3) != 0) or (i4 != 0 and FF_E2E_IrCount(FF_E2E_irHero, i4) != 0) then
        set okIng = 0
    endif
    call FF_E2E_Row("recipe,name=" + name + ",res=" + I2S(FF_E2E_IrCount(FF_E2E_irHero, res)) + ",consumed=" + I2S(okIng))
    call FF_E2E_IrClear(FF_E2E_irHero)
endfunction

function FF_E2E_IrTestCap takes integer rawId, integer cap returns nothing
    local integer k = 0
    local integer beforeCap = 0
    local integer afterCap = 0
    call FF_E2E_IrClear(FF_E2E_irHero)
    loop
        exitwhen k >= cap
        call UnitAddItemById(FF_E2E_irHero, rawId)
        set k = k + 1
    endloop
    set beforeCap = FF_E2E_IrCount(FF_E2E_irHero, rawId)
    call UnitAddItemById(FF_E2E_irHero, rawId)
    set afterCap = FF_E2E_IrCount(FF_E2E_irHero, rawId)
    call FF_E2E_Row("cap,id=" + FF_us_Id2S(rawId) + ",cap=" + I2S(cap) + ",before=" + I2S(beforeCap) + ",after=" + I2S(afterCap))
    call FF_E2E_IrClear(FF_E2E_irHero)
endfunction

function FF_E2E_IrTestBan takes string name, integer heroId, integer itemId, integer want returns nothing
    local unit h = CreateUnit(Player(0), heroId, 0.0, -256.0, 0.0)
    local integer got
    call UnitAddItemById(h, itemId)
    set got = FF_E2E_IrCount(h, itemId)
    call FF_E2E_Row("ban,name=" + name + ",got=" + I2S(got) + ",want=" + I2S(want))
    call FF_E2E_IrClear(h)
    call RemoveUnit(h)
    set h = null
endfunction

function FF_E2E_IrTestCombo takes integer a, integer b returns nothing
    local integer ca
    local integer cb
    call FF_E2E_IrClear(FF_E2E_irHero)
    call UnitAddItemById(FF_E2E_irHero, a)
    call UnitAddItemById(FF_E2E_irHero, b)
    set ca = FF_E2E_IrCount(FF_E2E_irHero, a)
    set cb = FF_E2E_IrCount(FF_E2E_irHero, b)
    call FF_E2E_Row("combo,a=" + FF_us_Id2S(a) + ",b=" + FF_us_Id2S(b) + ",ca=" + I2S(ca) + ",cb=" + I2S(cb))
    call FF_E2E_IrClear(FF_E2E_irHero)
endfunction

function FF_E2E_IrHorseCheck takes nothing returns nothing
    local integer spent = 500000 - GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("horse,item=stel,spent=" + I2S(spent) + ",carried=" + I2S(FF_E2E_IrCount(FF_E2E_irHorse, 'stel')))
    call RemoveUnit(FF_E2E_irHorse)
    call RemoveUnit(FF_E2E_irHero)
    set FF_E2E_irHorse = null
    set FF_E2E_irHero = null
    set FF_E2E_irShop = null
    call FF_E2E_Done()
endfunction

function FF_E2E_IrHorseBuy takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_irShop, 'stel')
    call FF_E2E_After(0.8, function FF_E2E_IrHorseCheck)
endfunction

function FF_E2E_IrPhase2 takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    // Caps (max-1 and max-2).
    call FF_E2E_IrTestCap('rat9', 1)
    call FF_E2E_IrTestCap('stwa', 1)
    call FF_E2E_IrTestCap('mcou', 1)
    call FF_E2E_IrTestCap('I02J', 1)
    call FF_E2E_IrTestCap('rwiz', 1)
    call FF_E2E_IrTestCap('ofro', 1)
    call FF_E2E_IrTestCap('I042', 1)
    call FF_E2E_IrTestCap('ratf', 1)
    call FF_E2E_IrTestCap('ckng', 1)
    call FF_E2E_IrTestCap('I03C', 1)
    call FF_E2E_IrTestCap('belv', 1)
    call FF_E2E_IrTestCap('tmmt', 1)
    call FF_E2E_IrTestCap('rde3', 1)
    call FF_E2E_IrTestCap('bgst', 1)
    call FF_E2E_IrTestCap('cnob', 1)
    call FF_E2E_IrTestCap('ciri', 1)
    call FF_E2E_IrTestCap('rlif', 1)
    call FF_E2E_IrTestCap('nspi', 1)
    call FF_E2E_IrTestCap('I006', 2)
    // I009 (Shockwave, base woms) stacks charges in one inventory slot on real WC3 3.0.
    call FF_E2E_IrClear(FF_E2E_irHero)
    call UnitAddItemById(FF_E2E_irHero, 'I009')
    call UnitAddItemById(FF_E2E_irHero, 'I009')
    call FF_E2E_Row("stack,id=I009,slots=" + I2S(FF_E2E_IrCount(FF_E2E_irHero, 'I009')) + ",charges=" + I2S(GetItemCharges(GetItemOfTypeFromUnitBJ(FF_E2E_irHero, 'I009'))))
    call FF_E2E_IrClear(FF_E2E_irHero)

    // Hero bans + Paladin control.
    call FF_E2E_IrTestBan("edge_desc", 'E007', 'desc', 0)
    call FF_E2E_IrTestBan("edge_scepter", 'E007', 'I01H', 0)
    call FF_E2E_IrTestBan("bm_katana", 'O003', 'rat9', 0)
    call FF_E2E_IrTestBan("bm_tusk", 'O003', 'stwa', 0)
    call FF_E2E_IrTestBan("bm_nspi", 'O003', 'nspi', 0)
    call FF_E2E_IrTestBan("dh_evtl", 'E00F', 'evtl', 0)
    call FF_E2E_IrTestBan("ranger_modt", 'H02D', 'modt', 0)
    call FF_E2E_IrTestBan("mk_tret", 'H00A', 'tret', 0)
    call FF_E2E_IrTestBan("sk_wind", 'O00X', 'I04A', 0)
    call FF_E2E_IrTestBan("pala_desc", 'H005', 'desc', 1)
    call FF_E2E_IrTestBan("pala_scepter", 'H005', 'I01H', 1)

    // Pairwise combo limits (rag1 / hval / evtl).
    call FF_E2E_IrTestCombo('rag1', 'hval')
    call FF_E2E_IrTestCombo('rag1', 'evtl')
    call FF_E2E_IrTestCombo('hval', 'rag1')
    call FF_E2E_IrTestCombo('hval', 'evtl')
    call FF_E2E_IrTestCombo('evtl', 'rag1')
    call FF_E2E_IrTestCombo('evtl', 'hval')

    // Pack Horse real-shop purchase of Staff of Teleportation ('stel') at n007.
    set FF_E2E_irShop = FF_E2E_Nearest(Player(PLAYER_NEUTRAL_PASSIVE), 'n007', -3136.0, 3008.0)
    set FF_E2E_irHorse = CreateUnit(Player(0), 'hrdh', GetUnitX(FF_E2E_irShop) + 90.0, GetUnitY(FF_E2E_irShop) - 90.0, 0.0)
    call SetUnitMoveSpeed(FF_E2E_irHorse, 0.0)
    call IssueImmediateOrder(FF_E2E_irHorse, "holdposition")
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 500000)
    call FF_E2E_After(2.0, function FF_E2E_IrHorseBuy)
endfunction

function FF_E2E_IrStart takes nothing returns nothing
    call FF_E2E_Ok()
    set FF_E2E_irHero = CreateUnit(Player(0), 'H005', 0.0, -256.0, 0.0)
    call SetHeroLevel(FF_E2E_irHero, 10, false)
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 500000)

    // All 19 item recipes.
    call FF_E2E_IrTestRecipe("miRaculix_Amulett", 'I00Z', 'I001', 'prvt', 'pmna', 'I012')
    call FF_E2E_IrTestRecipe("Druids_Amulet", 'I02O', 'I001', 'rwiz', 'rlif', 'I030')
    call FF_E2E_IrTestRecipe("Amulet_of_Clarity", 'I02X', 'I001', 'rwiz', 0, 'I02N')
    call FF_E2E_IrTestRecipe("Amulet_of_Vigor", 'I03Z', 'I001', 'mcou', 0, 'I03Y')
    call FF_E2E_IrTestRecipe("Guardian_Shield", 'I02W', 'I001', 'I00F', 0, 'I031')
    call FF_E2E_IrTestRecipe("Fist_of_the_Titans", 'I00B', 'bgst', 'rlif', 'ckng', 'I00X')
    call FF_E2E_IrTestRecipe("Natures_Blessing", 'I02L', 'I02J', 'I00D', 0, 'I02M')
    call FF_E2E_IrTestRecipe("Ice_Claws", 'I00K', 'I003', 'ratf', 'I03C', 'I00W')
    call FF_E2E_IrTestRecipe("Holy_Maiden", 'I00L', 'rde3', 'rlif', 'prvt', 'I00V')
    call FF_E2E_IrTestRecipe("LightSpeed_Shoes", 'I00M', 'belv', 'I00E', 'tmmt', 'I00U')
    call FF_E2E_IrTestRecipe("Night_Terror", 'I00Q', 'brac', 'rde3', 'I00D', 'I00T')
    call FF_E2E_IrTestRecipe("Ninja_Cloak", 'I00P', 'pinv', 'clsd', 'cnob', 'I00R')
    call FF_E2E_IrTestRecipe("Ring_of_Superiority", 'I00O', 'sbch', 'ward', 'I00C', 'I00A')
    call FF_E2E_IrTestRecipe("Scepter_of_the_Archmage", 'I00N', 'rwiz', 'ciri', 'crys', 'I00Y')
    call FF_E2E_IrTestRecipe("Staff_of_Sanctuary", 'I00S', 'I00F', 'brac', 'I02J', 'I010')
    call FF_E2E_IrTestRecipe("Demogorgons_Scepter", 'I01I', 'bgst', 'desc', 0, 'I01H')
    call FF_E2E_IrTestRecipe("Chaos_Cloak", 'I01S', 'rst1', 'clfm', 0, 'I01R')
    call FF_E2E_IrTestRecipe("Amulet_of_the_Wind", 'cnob', 'I04B', 0, 0, 'I04A')
    call FF_E2E_IrTestRecipe("Forked_Fury", 'I02U', 'I03C', 'ratf', 0, 'rat6')

    call FF_E2E_After(0.5, function FF_E2E_IrPhase2)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("items_recipes")
    call FF_E2E_After(3.0, function FF_E2E_IrStart)
endfunction
