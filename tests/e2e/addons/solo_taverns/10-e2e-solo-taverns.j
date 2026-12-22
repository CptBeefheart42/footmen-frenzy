// e2e scenario "solo_taverns": real WC3 3.0 verification of Solo's dynamic Hero Draft Tavern ('nTDP', Next Page 'hTNP')
// req: REQ-SHOP-001 REQ-HERO-001
// and Hero Altar ('hhou', Next/Prev Page 'h02U'/'h02V' without shop-page interference, plus 2-hero purchase cap).

globals
    unit FF_E2E_stAltar = null
    unit FF_E2E_stPatron = null
    integer FF_E2E_stPage0Hero = 0
endglobals

function FF_E2E_StStep4Finish takes nothing returns nothing
    local integer key = GetHandleId(FF_E2E_stAltar)
    local integer pAfterPrev = LoadInteger(GST_Hash, key, 900)
    local boolean sel = IsUnitSelected(FF_E2E_stAltar, Player(0))
    local unit stray = FF_E2E_Nearest(Player(0), 'h02V', GetUnitX(FF_E2E_stAltar), GetUnitY(FF_E2E_stAltar))
    local integer buysAfter2 = 0
    local integer buysAfter3 = 0
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("altar_prev,page=" + I2S(pAfterPrev) + ",sel=" + FF_E2E_Bool(sel) + ",stray=" + FF_E2E_Bool(stray != null))
    set stray = null
    // Buy 2 heroes from Altar page 1 ('E00E' & 'N027' are always slots 1 & 2 on page 1) -> allowed; 3rd -> blocked.
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 50000)
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_FOOD_CAP, 300)
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_stAltar, 'E00E')
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_stAltar, 'N027')
    set buysAfter2 = udg_altar_hero_purchases[1]
    call IssueNeutralImmediateOrderById(Player(0), FF_E2E_stAltar, 'E00E')
    set buysAfter3 = udg_altar_hero_purchases[1]
    call FF_E2E_Row("altar_buy,after2=" + I2S(buysAfter2) + ",after3=" + I2S(buysAfter3))
    call FF_E2E_Done()
endfunction

function FF_E2E_StStep3AltarNextDone takes nothing returns nothing
    local integer key = GetHandleId(FF_E2E_stAltar)
    local integer pAfterNext = LoadInteger(GST_Hash, key, 900)
    local boolean sel = IsUnitSelected(FF_E2E_stAltar, Player(0))
    local unit stray = FF_E2E_Nearest(Player(0), 'h02U', GetUnitX(FF_E2E_stAltar), GetUnitY(FF_E2E_stAltar))
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("altar_next,page=" + I2S(pAfterNext) + ",sel=" + FF_E2E_Bool(sel) + ",stray=" + FF_E2E_Bool(stray != null))
    set stray = null
    // Click Previous Page ('h02V') via real X11 click at bottom-right cell (0.937, 0.947).
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq tap 0.937 0.947;shot")
    call FF_E2E_After(5.0, function FF_E2E_StStep4Finish)
endfunction

function FF_E2E_StStep2AltarReady takes nothing returns nothing
    local integer key = GetHandleId(FF_E2E_stAltar)
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("altar_init,page=" + I2S(LoadInteger(GST_Hash, key, 900)))
    if GetLocalPlayer() == Player(0) then
        call ClearSelection()
        call SelectUnit(FF_E2E_stAltar, true)
    endif
    // Click Next Page ('h02U') via real X11 click at bottom-right cell (0.937, 0.947).
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq tap 0.937 0.947;shot")
    call FF_E2E_After(5.0, function FF_E2E_StStep3AltarNextDone)
endfunction

function FF_E2E_StStep1DraftNextDone takes nothing returns nothing
    local unit stray = FF_E2E_Nearest(Player(0), 'hTNP', GetUnitX(DraftShop[1]), GetUnitY(DraftShop[1]))
    local boolean sel = DraftShop[1] != null and IsUnitSelected(DraftShop[1], Player(0))
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("draft_next,page=" + I2S(DraftPage[1]) + ",changed=" + FF_E2E_Bool(DraftShown[10] != FF_E2E_stPage0Hero) + ",sel=" + FF_E2E_Bool(sel) + ",stray=" + FF_E2E_Bool(stray != null))
    set stray = null
    // Now spawn Solo Hero Altar ('hhou') for Player(0) + patron unit; wait 2.5s for 1s scan to populate + patron aura.
    set FF_E2E_stAltar = CreateUnit(Player(0), 'hhou', -2400.0, 2200.0, 270.0)
    set FF_E2E_stPatron = CreateUnit(Player(0), 'hfoo', -2400.0, 2080.0, 90.0)
    call PauseUnit(FF_E2E_stPatron, true)
    call FF_E2E_After(2.5, function FF_E2E_StStep2AltarReady)
endfunction

function FF_E2E_StWaitDraft takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    if DraftShop[1] == null or DraftWisp[1] == null then
        call FF_E2E_After(1.0, function FF_E2E_StWaitDraft)
        return
    endif
    call FF_E2E_Ok()
    set FF_E2E_stPage0Hero = DraftShown[10]
    call FF_E2E_Row("draft_init,page=" + I2S(DraftPage[1]) + ",has_hero=" + FF_E2E_Bool(FF_E2E_stPage0Hero != 0))
    if GetLocalPlayer() == Player(0) then
        call ClearSelection()
        call SelectUnit(DraftShop[1], true)
    endif
    // Click Next Page ('hTNP') via real X11 click at bottom-right cell (0.937, 0.947).
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq tap 0.937 0.947;shot")
    call FF_E2E_After(5.0, function FF_E2E_StStep1DraftNextDone)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.542"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("solo_taverns")
    call FF_E2E_After(3.0, function FF_E2E_StWaitDraft)
endfunction
