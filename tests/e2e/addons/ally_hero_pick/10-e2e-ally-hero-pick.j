// e2e scenario "ally_hero_pick" (799X): real-client verification of mass-start ally hero pick.
//   1. Slot 1 (real client) picks their own hero before mass via real command-card tap on Tavern_HeroShop[1]
//      (5/10 food: a hero costs 5, every player has room for a second click).
//   2. Mass starts: HeroPick_AllyPickOpen becomes true; unpicked slots 2 & 3 get NO forced random hero.
//   3. Slot 1 selects Team 1's Hero Tavern (Tavern_HeroShop[1]), opening the Ally Chooser dialog, clicks ally slot 2,
//      then buys a hero for slot 2 in the Hero Tavern (real command-card tap, no paging).
//   4. Verifies slot 1 still has 1 hero (5/10 food, unchanged by the ally pick), slot 2 received the chosen hero
//      (5/10 food), and unpicked slot 3 still has no forced random hero.

globals
    integer FF_E2E_ahWaited = 0
endglobals

function FF_E2E_AhFood takes integer slot returns string
    local player p = Player(slot - 1)
    local string s = I2S(GetPlayerState(p, PLAYER_STATE_RESOURCE_FOOD_USED)) + "/" + I2S(GetPlayerState(p, PLAYER_STATE_RESOURCE_FOOD_CAP))
    set p = null
    return s
endfunction

function FF_E2E_AhSelectShop takes nothing returns nothing
    if GetLocalPlayer() == Player(0) then
        call ClearSelection()
        call SelectUnit(Tavern_HeroShop[1], true)
    endif
endfunction

function FF_E2E_AhFinish takes nothing returns nothing
    call FF_E2E_Row("final,h1=" + FF_E2E_Bool(udg_herO[1] != null) + ",h2=" + FF_E2E_Bool(udg_herO[2] != null) + ",h2id=" + FF_us_Id2S(GetUnitTypeId(udg_herO[2])) + ",h3=" + FF_E2E_Bool(udg_herO[3] != null) + ",food1=" + FF_E2E_AhFood(1) + ",food2=" + FF_E2E_AhFood(2))
    call FF_E2E_Done()
endfunction

function FF_E2E_AhPickAlly takes nothing returns nothing
    // Selecting Tavern_HeroShop[1] while slot 1 already has a hero opens the Ally Chooser dialog (3 buttons:
    // slot 2, slot 3, Cancel). Tapping 0.5 0.510 picks slot 2: slot 1 gets a wisp and the Hero Tavern selected.
    // Slot 1's own hero came from the top-left button (category 1), which Single Draft then empties for the team;
    // tapping the button next to it (category 2) buys that hero for slot 2.
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq wait 1; shot; tap 0.5 0.510; wait 2; shot; tap 0.8322 0.8108; wait 1; shot")
    call FF_E2E_AhSelectShop()
    call FF_E2E_After(8.0, function FF_E2E_AhFinish)
endfunction

function FF_E2E_AhAtMass takes nothing returns nothing
    call FF_E2E_Row("mass,t=" + I2S(FF_E2E_Now()) + ",open=" + FF_E2E_Bool(HeroPick_AllyPickOpen) + ",h1=" + FF_E2E_Bool(udg_herO[1] != null) + ",h2=" + FF_E2E_Bool(udg_herO[2] != null) + ",h3=" + FF_E2E_Bool(udg_herO[3] != null) + ",shop1=" + FF_E2E_Bool(Tavern_HeroShop[1] != null))
    call FF_E2E_After(1.0, function FF_E2E_AhPickAlly)
endfunction

function FF_E2E_AhWaitMass takes nothing returns nothing
    if not udg_mass_active then
        set FF_E2E_ahWaited = FF_E2E_ahWaited + 1
        if FF_E2E_ahWaited > 180 then
            call FF_E2E_Row("mass,timeout=180")
            call FF_E2E_Done()
            return
        endif
        call FF_E2E_After(1.0, function FF_E2E_AhWaitMass)
        return
    endif
    call FF_E2E_After(2.0, function FF_E2E_AhAtMass)
endfunction

function FF_E2E_AhAfterSlot1 takes nothing returns nothing
    call FF_E2E_Row("slot1,open=" + FF_E2E_Bool(HeroPick_AllyPickOpen) + ",h1=" + FF_E2E_Bool(udg_herO[1] != null) + ",h1id=" + FF_us_Id2S(GetUnitTypeId(udg_herO[1])) + ",food1=" + FF_E2E_AhFood(1))
    call FF_E2E_After(1.0, function FF_E2E_AhWaitMass)
endfunction

function FF_E2E_AhTapSlot1 takes nothing returns nothing
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq tap 0.7799 0.8108")
    call FF_E2E_After(4.0, function FF_E2E_AhAfterSlot1)
endfunction

function FF_E2E_AhSelectSlot1 takes nothing returns nothing
    call FF_E2E_AhSelectShop()
    call FF_E2E_After(1.0, function FF_E2E_AhTapSlot1)
endfunction

function FF_E2E_AhPickSlot1 takes nothing returns nothing
    if Tavern_HeroShop[1] == null then
        call FF_E2E_After(1.0, function FF_E2E_AhPickSlot1)
        return
    endif
    call FF_E2E_Ok()
    // Wait 3s after Tavern_HeroShop[1] appears so the tavern UI and stock are settled before tapping.
    call FF_E2E_After(3.0, function FF_E2E_AhSelectSlot1)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("ally_hero_pick")
    if Tavern_HeroShop[1] == null then
        set FF_E2E_phase = FF_E2E_phase + 1
        call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " click 0.5 0.542")
    endif
    call FF_E2E_After(1.0, function FF_E2E_AhPickSlot1)
endfunction
