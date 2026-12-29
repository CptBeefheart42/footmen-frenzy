// Shared script of the e2e scenarios "ally_hero_pick" and "leaver_hero_pick" (799X): slot 1, the real client, picks a
// hero for a teammate by real clicks in the team's Hero Tavern. Each scenario defines FF_E2E_AhLeaver.
//   slot1      slot 1 buys their own hero before the mass (a hero costs 5 food; everyone has room for a second click)
//   ally case  the mass begins: teammates 2 and 3 get no random hero (`mass`); slot 1 buys a hero, the dialog "Who is
//              this hero for?" opens, and the click on its first button gives the hero to slot 2
//   leaver     the map's own kick removes slot 3 before the mass (`left`); slot 1 buys a hero, which goes to slot 3
//              without a question: slot 2 still plays and can pick for themselves
//   final      who has a hero, and the food of the three players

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
    call FF_E2E_Row("final,mass=" + FF_E2E_Bool(udg_mass_active) + ",h1=" + FF_E2E_Bool(udg_herO[1] != null) + ",h2=" + FF_E2E_Bool(udg_herO[2] != null) + ",h2id=" + FF_us_Id2S(GetUnitTypeId(udg_herO[2])) + ",h3=" + FF_E2E_Bool(udg_herO[3] != null) + ",h3owner=" + I2S(GetPlayerId(GetOwningPlayer(udg_herO[3])) + 1) + ",food1=" + FF_E2E_AhFood(1) + ",food2=" + FF_E2E_AhFood(2) + ",food3=" + FF_E2E_AhFood(3))
    call FF_E2E_Done()
endfunction

// Slot 1's own hero came from the tavern's first button, which Single Draft then empties for the team; the button next
// to it buys the hero for the teammate. With two teammates in need the dialog's first button names slot 2.
function FF_E2E_AhPickAlly takes nothing returns nothing
    local string steps = " seq wait 1; shot; tap 0.8322 0.8108; wait 2; shot"
    if not FF_E2E_AhLeaver() then
        set steps = steps + "; tap 0.5 0.510; wait 2; shot"
    endif
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + steps)
    call FF_E2E_AhSelectShop()
    call FF_E2E_After(12.0, function FF_E2E_AhFinish)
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

function FF_E2E_AhLeft takes nothing returns nothing
    call FF_E2E_Row("left,slot=3,state=" + FF_E2E_State(Player(2)) + ",mass=" + FF_E2E_Bool(udg_mass_active) + ",base=" + FF_E2E_Bool(FF_UnitAlive(udg_base[3])) + ",h3=" + FF_E2E_Bool(udg_herO[3] != null))
    call FF_E2E_AhPickAlly()
endfunction

function FF_E2E_AhKick takes nothing returns nothing
    set FF_afk_slot = 3
    call TriggerExecute(FF_afk_kickHook)
    call FF_E2E_After(2.0, function FF_E2E_AhLeft)
endfunction

function FF_E2E_AhAfterSlot1 takes nothing returns nothing
    call FF_E2E_Row("slot1,open=" + FF_E2E_Bool(HeroPick_AllyPickOpen) + ",h1=" + FF_E2E_Bool(udg_herO[1] != null) + ",h1id=" + FF_us_Id2S(GetUnitTypeId(udg_herO[1])) + ",food1=" + FF_E2E_AhFood(1))
    if FF_E2E_AhLeaver() then
        call FF_E2E_After(1.0, function FF_E2E_AhKick)
    else
        call FF_E2E_After(1.0, function FF_E2E_AhWaitMass)
    endif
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
