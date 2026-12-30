// e2e scenario "base_death_no_revive": verifies that when a player's base is destroyed,
// their hero does NOT revive via Ankh of Reincarnation ('ankh') or Reincarnation skills
// ('A0TN' on E00U, 'A0NM' on H03U) during the 20s SafeRemoval grace period.

globals
    unit FF_E2E_bdAnkhHero = null
    unit FF_E2E_bdSkillHero1 = null
    unit FF_E2E_bdSkillHero2 = null
endglobals

function FF_E2E_BdAlive takes unit u returns integer
    if u != null and GetUnitTypeId(u) != 0 and GetUnitState(u, UNIT_STATE_LIFE) > 0.405 then
        return 1
    endif
    return 0
endfunction

function FF_E2E_BdCheck takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    call FF_E2E_Row("no_revive,case=ankh,alive=" + I2S(FF_E2E_BdAlive(FF_E2E_bdAnkhHero)))
    call FF_E2E_Row("no_revive,case=reincarn_A0TN,alive=" + I2S(FF_E2E_BdAlive(FF_E2E_bdSkillHero1)))
    call FF_E2E_Row("no_revive,case=reincarn_A0NM,alive=" + I2S(FF_E2E_BdAlive(FF_E2E_bdSkillHero2)))
    call FF_E2E_Done()
endfunction

function FF_E2E_BdDestroyBases takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    // Destroy one base on each of Teams 2, 3, and 4 so no team is eliminated.
    call KillUnit(udg_base[4])
    call KillUnit(udg_base[7])
    call KillUnit(udg_base[10])
    // Wait 10s: past Ankh (5-7s) and Reincarnation (1-5s) revival, inside 20s SafeRemoval grace.
    call FF_E2E_After(10.0, function FF_E2E_BdCheck)
endfunction

function FF_E2E_BdStart takes nothing returns nothing
    call FF_E2E_Ok()
    // Seat 4 (Player 3, Team 2): Paladin with Ankh of Reincarnation.
    set FF_E2E_bdAnkhHero = CreateUnit(Player(3), 'H005', 0.0, -256.0, 0.0)
    call UnitAddItemById(FF_E2E_bdAnkhHero, 'ankh')
    // Seat 7 (Player 6, Team 3): Hero E00U with Reincarnation ('A0TN').
    set FF_E2E_bdSkillHero1 = CreateUnit(Player(6), 'E00U', 200.0, -256.0, 0.0)
    call SetHeroLevel(FF_E2E_bdSkillHero1, 10, false)
    call SelectHeroSkill(FF_E2E_bdSkillHero1, 'A0TN')
    // Seat 10 (Player 9, Team 4): Hero H03U with Reincarnation ('A0NM').
    set FF_E2E_bdSkillHero2 = CreateUnit(Player(9), 'H03U', -200.0, -256.0, 0.0)
    call SetHeroLevel(FF_E2E_bdSkillHero2, 10, false)
    call SelectHeroSkill(FF_E2E_bdSkillHero2, 'A0NM')

    call FF_E2E_Row("setup,ankh=" + I2S(FF_E2E_BdAlive(FF_E2E_bdAnkhHero)) + ",skill1=" + I2S(GetUnitAbilityLevel(FF_E2E_bdSkillHero1, 'A0TN')) + ",skill2=" + I2S(GetUnitAbilityLevel(FF_E2E_bdSkillHero2, 'A0NM')))
    call FF_E2E_After(1.0, function FF_E2E_BdDestroyBases)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return "0.5 0.478"
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("base_death_no_revive")
    call FF_E2E_After(3.0, function FF_E2E_BdStart)
endfunction
