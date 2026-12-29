// e2e scenario "hook": verifies both Hook abilities in real Warcraft III 3.0:
//   - Justice Hook ('A0GU' on The Guard 'E010')
//   - Fetch        ('A0L3' on Chieftan's Companion 'H04F')
// Checks enemy pull + Firebolt damage on return, ally ignore, and TP-cancel ('stwp').

globals
    unit FF_E2E_hkCaster = null
    unit FF_E2E_hkTarget = null
    real FF_E2E_hkHpBefore = 0.0
    integer FF_E2E_hkAbil = 0
    string FF_E2E_hkName = ""
endglobals

function FF_E2E_HkDist takes real x1, real y1, real x2, real y2 returns integer
    local real dx = x2 - x1
    local real dy = y2 - y1
    return R2I(SquareRoot(dx * dx + dy * dy) + 0.5)
endfunction

function FF_E2E_HkCleanup takes nothing returns nothing
    if FF_E2E_hkTarget != null then
        call RemoveUnit(FF_E2E_hkTarget)
        set FF_E2E_hkTarget = null
    endif
    if FF_E2E_hkCaster != null then
        call RemoveUnit(FF_E2E_hkCaster)
        set FF_E2E_hkCaster = null
    endif
endfunction

function FF_E2E_HkSpawnCaster takes integer heroId, integer abilId returns nothing
    set FF_E2E_hkCaster = CreateUnit(Player(0), heroId, 0.0, -256.0, 0.0)
    set udg_herO[1] = FF_E2E_hkCaster
    call SetUnitInvulnerable(FF_E2E_hkCaster, true)
    call SetHeroLevel(FF_E2E_hkCaster, 6, false)
    call SelectHeroSkill(FF_E2E_hkCaster, abilId)
    call SetUnitAbilityLevel(FF_E2E_hkCaster, abilId, 2)
    call BlzSetUnitMaxMana(FF_E2E_hkCaster, 10000)
    call SetUnitState(FF_E2E_hkCaster, UNIT_STATE_MANA, 10000.0)
endfunction

function FF_E2E_HkPhase5Check takes nothing returns nothing
    local integer dist = FF_E2E_HkDist(0.0, -256.0, GetUnitX(FF_E2E_hkTarget), GetUnitY(FF_E2E_hkTarget))
    local integer dmg = R2I(FF_E2E_hkHpBefore - GetWidgetLife(FF_E2E_hkTarget) + 0.5)
    call FF_E2E_Row("hook_tp,abil=A0GU,dist=" + I2S(dist) + ",dmg=" + I2S(dmg))
    call FF_E2E_HkCleanup()
    call FF_E2E_Done()
endfunction

function FF_E2E_HkPhase5Tp takes nothing returns nothing
    local item tp = UnitAddItemById(FF_E2E_hkCaster, 'stwp')
    call UnitUseItemTarget(FF_E2E_hkCaster, tp, udg_base[1])
    set tp = null
    call FF_E2E_After(1.5, function FF_E2E_HkPhase5Check)
endfunction

function FF_E2E_HkPhase5Start takes nothing returns nothing
    call FF_E2E_HkSpawnCaster('E010', 'A0GU')
    set FF_E2E_hkTarget = CreateUnit(Player(3), 'hkni', 600.0, -256.0, 180.0)
    call PauseUnit(FF_E2E_hkTarget, true)
    set FF_E2E_hkHpBefore = GetWidgetLife(FF_E2E_hkTarget)
    call IssuePointOrder(FF_E2E_hkCaster, "carrionswarm", 600.0, -256.0)
    call FF_E2E_After(0.45, function FF_E2E_HkPhase5Tp)
endfunction

function FF_E2E_HkPhase4Check takes nothing returns nothing
    local integer moved = FF_E2E_HkDist(300.0, -256.0, GetUnitX(FF_E2E_hkTarget), GetUnitY(FF_E2E_hkTarget))
    call FF_E2E_Row("hook_ally,abil=A0L3,moved=" + I2S(moved))
    call FF_E2E_HkCleanup()
    call FF_E2E_After(0.3, function FF_E2E_HkPhase5Start)
endfunction

function FF_E2E_HkPhase4Start takes nothing returns nothing
    call FF_E2E_HkSpawnCaster('H04F', 'A0L3')
    set FF_E2E_hkTarget = CreateUnit(Player(1), 'hkni', 300.0, -256.0, 180.0)
    call PauseUnit(FF_E2E_hkTarget, true)
    call IssuePointOrder(FF_E2E_hkCaster, "carrionswarm", 500.0, -256.0)
    call FF_E2E_After(2.5, function FF_E2E_HkPhase4Check)
endfunction

function FF_E2E_HkPhase3Check takes nothing returns nothing
    local integer dist = FF_E2E_HkDist(GetUnitX(FF_E2E_hkCaster), GetUnitY(FF_E2E_hkCaster), GetUnitX(FF_E2E_hkTarget), GetUnitY(FF_E2E_hkTarget))
    local integer dmg = R2I(FF_E2E_hkHpBefore - GetWidgetLife(FF_E2E_hkTarget) + 0.5)
    call FF_E2E_Row("hook_pull,abil=A0L3,dist=" + I2S(dist) + ",dmg=" + I2S(dmg))
    call FF_E2E_HkCleanup()
    call FF_E2E_After(0.3, function FF_E2E_HkPhase4Start)
endfunction

function FF_E2E_HkPhase3Start takes nothing returns nothing
    call FF_E2E_HkSpawnCaster('H04F', 'A0L3')
    set FF_E2E_hkTarget = CreateUnit(Player(3), 'hkni', 450.0, -256.0, 180.0)
    call PauseUnit(FF_E2E_hkTarget, true)
    set FF_E2E_hkHpBefore = GetWidgetLife(FF_E2E_hkTarget)
    call IssuePointOrder(FF_E2E_hkCaster, "carrionswarm", 450.0, -256.0)
    call FF_E2E_After(2.0, function FF_E2E_HkPhase3Check)
endfunction

function FF_E2E_HkPhase2Check takes nothing returns nothing
    local integer moved = FF_E2E_HkDist(300.0, -256.0, GetUnitX(FF_E2E_hkTarget), GetUnitY(FF_E2E_hkTarget))
    call FF_E2E_Row("hook_ally,abil=A0GU,moved=" + I2S(moved))
    call FF_E2E_HkCleanup()
    call FF_E2E_After(0.3, function FF_E2E_HkPhase3Start)
endfunction

function FF_E2E_HkPhase2Start takes nothing returns nothing
    call FF_E2E_HkSpawnCaster('E010', 'A0GU')
    set FF_E2E_hkTarget = CreateUnit(Player(1), 'hkni', 300.0, -256.0, 180.0)
    call PauseUnit(FF_E2E_hkTarget, true)
    call IssuePointOrder(FF_E2E_hkCaster, "carrionswarm", 500.0, -256.0)
    call FF_E2E_After(2.5, function FF_E2E_HkPhase2Check)
endfunction

function FF_E2E_HkPhase1Check takes nothing returns nothing
    local integer dist = FF_E2E_HkDist(GetUnitX(FF_E2E_hkCaster), GetUnitY(FF_E2E_hkCaster), GetUnitX(FF_E2E_hkTarget), GetUnitY(FF_E2E_hkTarget))
    local integer dmg = R2I(FF_E2E_hkHpBefore - GetWidgetLife(FF_E2E_hkTarget) + 0.5)
    call FF_E2E_Row("hook_pull,abil=A0GU,dist=" + I2S(dist) + ",dmg=" + I2S(dmg))
    call FF_E2E_HkCleanup()
    call FF_E2E_After(0.3, function FF_E2E_HkPhase2Start)
endfunction

function FF_E2E_HkStart takes nothing returns nothing
    call FF_E2E_Ok()
    call FF_E2E_HkSpawnCaster('E010', 'A0GU')
    set FF_E2E_hkTarget = CreateUnit(Player(3), 'hkni', 450.0, -256.0, 180.0)
    call PauseUnit(FF_E2E_hkTarget, true)
    set FF_E2E_hkHpBefore = GetWidgetLife(FF_E2E_hkTarget)
    call IssuePointOrder(FF_E2E_hkCaster, "carrionswarm", 450.0, -256.0)
    call FF_E2E_After(2.0, function FF_E2E_HkPhase1Check)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("hook")
    call FF_E2E_After(3.0, function FF_E2E_HkStart)
endfunction
