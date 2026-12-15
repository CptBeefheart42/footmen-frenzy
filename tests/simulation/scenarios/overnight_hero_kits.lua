-- Exercise the ported hero kits and scripted spells on both 799X and Solo.
T.lobby()
T.boot()

local ENEMY_SLOT = T.map == "799x" and 4 or 5
local ALLY_SLOT  = T.map == "799x" and 2 or 1

local dmgLog = {}
function UnitDamageTarget(source, victim, value)
    if victim and victim.alive and value and value > 0 then
        dmgLog[victim] = (dmgLog[victim] or 0) + value
        victim.life = math.max(1, victim.life - value)
    end
    return true
end

T.check("Shere-Khan has the revised starting attributes and growth", function()
    Trig_set_hero_numbers_Actions()
    Trig_set_hero_stats_Actions()
    local slot
    for n = 1, udg_total_hero_count do
        if udg_hero_type[n] == T.id("O00X") then slot = n end
    end
    T.ok(slot ~= nil, "Shere-Khan is registered")
    T.eq(udg_hero_STR_base[slot], 17, "Strength")
    T.eq(udg_hero_AGI_base[slot], 19, "Agility")
    T.eq(udg_hero_INT_base[slot], T.map == "799x" and 15 or 14, "Intelligence")
    T.eq(udg_hero_STR_inc[slot], T.map == "799x" and 1.8 or 2.0, "Strength per level")
    T.eq(udg_hero_AGI_inc[slot], 2.5, "Agility per level")
    T.eq(udg_hero_INT_inc[slot], T.map == "799x" and 1.7 or 1.5, "Intelligence per level")
end)

T.check("overlapping Pounce casts keep damage on their own caster", function()
    local a, b = T.unit(1, "Hpal", 800, 800), T.unit(2, "Hpal", 850, 800)
    local target = T.unit(ENEMY_SLOT, "hfoo", 950, 800)
    SetUnitUserData(a, 111)
    SetUnitUserData(b, 222)
    SetUnitAbilityLevel(a, T.id("A0W4"), 1)
    SetUnitAbilityLevel(b, T.id("A0W5"), 1)
    T.cast(a, "A0W4", target)
    T.cast(b, "A0W5", target)
    T.eq(udg_Pounce_Damage[111], 75, "the first caster keeps rank-one damage")
    T.eq(udg_Pounce_Damage[222], 175, "the second caster keeps rank-three damage")
end)

T.check("Pounce and Akama get independent initialized state", function()
    T.ok(udg_Pounce_Group ~= nil, "Pounce group created at map init")
    T.ok(udg_Pounce_Group ~= udg_HCr_Caster_Group, "Pounce does not share the leap group")
    T.ok(AKV_Data ~= nil, "Akama's spell state was initialized")
end)

T.check("Akama Shadow Step spawns and cleans up the reveal eye", function()
    local akama = T.unit(1, "E00Z", 500, 500)
    local before = #T.unitsOf(1, "hkRv")
    T.cast(akama, "ASHS", { x = 600, y = 500 })
    T.advance(0.1)
    T.eq(#T.unitsOf(1, "hkRv"), before + 1, "reveal eye created on landing")
    T.advance(2.5)
    T.eq(#T.unitsOf(1, "hkRv"), before, "reveal eye removed after 2 s")
end)

T.check("Akama Veil of Silence spawns silence dummy at cast rank and cleans up", function()
    local akama = T.unit(1, "E00Z", 500, 500)
    SetUnitAbilityLevel(akama, T.id("AkSv"), 2)
    local before = #T.unitsOf(1, "h01K")
    T.cast(akama, "AkSv", { x = 500, y = 500 })
    local dummies = T.unitsOf(1, "h01K")
    T.eq(#dummies, before + 1, "silence dummy created")
    local dummy = dummies[#dummies]
    T.eq(GetUnitAbilityLevel(dummy, T.id("AkSi")), 2, "dummy silence matches cast rank")
    T.advance(15.5)
    T.eq(#T.unitsOf(1, "h01K"), before, "silence dummy cleaned up after 15 s veil expires")
end)

T.check("Gragas Barrel Roll, Drunken Fortitude, Body Slam, and Explosive Cask work end-to-end", function()
    T.unitType("hfoo", { life = 1000 })
    local gragas = T.unit(1, "HGr1", 0, 1800)
    for _, code in ipairs({ "AGr1", "AGr2", "AGr3", "AGr4" }) do
        UnitAddAbility(gragas, T.id(code))
        SetUnitAbilityLevel(gragas, T.id(code), 2)
    end

    -- Q: Barrel Roll damages enemy in blast radius
    local qTarget = T.unit(ENEMY_SLOT, "hfoo", 0, 2050)
    T.cast(gragas, "AGr1", { x = 0, y = 2050 })
    T.advance(3.5)
    T.ok(GetUnitState(qTarget, UNIT_STATE_LIFE) < 1000, "Barrel Roll dealt damage to enemy")

    -- W: Drunken Fortitude grants armor buff GF02, heals over 5 s, and cleans up
    T.unitType("HGr1", { life = 1000 })
    gragas.maxLife = 1000
    SetWidgetLife(gragas, 500)
    T.cast(gragas, "AGr2", gragas)
    T.ok(GetUnitAbilityLevel(gragas, T.id("GF02")) > 0, "Drunken Fortitude applied rank-2 armor buff")
    T.advance(6.0)
    T.eq(GetUnitAbilityLevel(gragas, T.id("GF02")), 0, "Drunken Fortitude armor buff expired cleanly")
    T.ok(GetUnitState(gragas, UNIT_STATE_LIFE) > 500, "Drunken Fortitude healed Gragas over duration")

    -- E: Body Slam moves Gragas toward target and damages enemy
    local eTarget = T.unit(ENEMY_SLOT, "hfoo", 300, 1800)
    local startX = GetUnitX(gragas)
    T.cast(gragas, "AGr3", { x = 350, y = 1800 })
    T.advance(1.2)
    T.ok(GetUnitX(gragas) > startX + 100, "Body Slam moved Gragas forward")
    T.ok(GetUnitState(eTarget, UNIT_STATE_LIFE) < 1000, "Body Slam damaged enemy on impact")

    -- R: Explosive Cask damages and knocks back enemy
    local rTarget = T.unit(ENEMY_SLOT, "hfoo", 600, 1800)
    T.cast(gragas, "AGr4", { x = 550, y = 1800 })
    T.advance(2.0)
    T.ok(GetUnitState(rTarget, UNIT_STATE_LIFE) < 1000, "Explosive Cask damaged enemy")
    T.ok(GetUnitX(rTarget) > 600, "Explosive Cask knocked enemy away from impact")
end)

T.check("Gul'dan Felbolt, Felfire Pulse, Soul Pact, and Nether Vortex work end-to-end", function()
    T.unitType("hfoo", { life = 1000 })
    local guldan = T.unit(1, "HOr1", -400, -400)
    for _, code in ipairs({ "AOz1", "AOz2", "AOz3", "AOz4" }) do
        UnitAddAbility(guldan, T.id(code))
        SetUnitAbilityLevel(guldan, T.id(code), 2)
    end

    -- Q: Felbolt flies to target point and damages enemy along path
    local qEnemy = T.unit(ENEMY_SLOT, "hfoo", -200, -400)
    T.cast(guldan, "AOz1", { x = -150, y = -400 })
    T.advance(1.0)
    T.ok(GetUnitState(qEnemy, UNIT_STATE_LIFE) < 1000, "Felbolt damaged enemy along ball path")

    -- W: Felfire Pulse damages enemy near ball
    local wHpBefore = GetUnitState(qEnemy, UNIT_STATE_LIFE)
    T.cast(guldan, "AOz2", guldan)
    T.advance(0.5)
    T.ok(GetUnitState(qEnemy, UNIT_STATE_LIFE) < wHpBefore, "Felfire Pulse damaged enemy near ball")

    -- R: Nether Vortex winds up for 0.5 s then damages enemy near ball
    local rHpBefore = GetUnitState(qEnemy, UNIT_STATE_LIFE)
    T.cast(guldan, "AOz4", guldan)
    T.advance(0.8)
    T.ok(GetUnitState(qEnemy, UNIT_STATE_LIFE) < rHpBefore, "Nether Vortex damaged enemy after windup")

    -- E: Soul Pact flies to ally and heals on arrival
    local ally = T.unit(ALLY_SLOT, "hfoo", -300, -350)
    SetUnitState(ally, UNIT_STATE_LIFE, 400)
    T.cast(guldan, "AOz3", ally)
    T.advance(1.0)
    T.ok(GetUnitState(ally, UNIT_STATE_LIFE) > 400, "Soul Pact healed ally on arrival")
end)

T.check("Guardian Psionic Recall spawns lantern and cleans up on recast or expiry", function()
    local guardian = T.unit(1, "H043", -600, 400)
    UnitAddAbility(guardian, T.id("ATfd"))
    SetUnitAbilityLevel(guardian, T.id("ATfd"), 2)
    local before = #T.unitsOf(1, "hGpy")
    T.cast(guardian, "ATfd", { x = -400, y = 400 })
    T.advance(0.1)
    T.eq(#T.unitsOf(1, "hGpy"), before + 1, "Psionic Recall spawned lantern")
    -- Recast replaces existing lantern rather than leaking a second one
    T.cast(guardian, "ATfd", { x = -350, y = 400 })
    T.advance(0.1)
    T.eq(#T.unitsOf(1, "hGpy"), before + 1, "Recasting Psionic Recall replaced previous lantern")
    T.advance(10.0)
    T.eq(#T.unitsOf(1, "hGpy"), before, "Psionic Recall lantern expired and cleaned up")
end)
