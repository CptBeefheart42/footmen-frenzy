T.lobby({[1]={name="Alchemist"}})
T.boot()
T.advance(2)
T.check("Chemical Rage restores the W-RC6 level base plus eight three-sided dice",function()
    local u = T.unit(1,"Nalc")
    UnitAddAbility(u,T.id("ANcr"))
    local original = GetTriggerUnit
    GetTriggerUnit = function() return u end
    for _,level in ipairs({1,4,12,18}) do
        u.level = level
        Trig_HERO_Alchemist_Chemical_Rage_Bounty_Actions()
        T.eq(BlzGetUnitIntegerField(u,UNIT_IF_GOLD_BOUNTY_AWARDED_BASE),udg_hero_bounty_base[level],"level "..level)
        T.eq(BlzGetUnitIntegerField(u,UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE),8,"dice")
        T.eq(BlzGetUnitIntegerField(u,UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE),3,"sides")
    end
    GetTriggerUnit = original
    T.ok(FFR9_AlchemistBeforeDamage == nil,"ordinary damage cannot reset the roll")
end)
