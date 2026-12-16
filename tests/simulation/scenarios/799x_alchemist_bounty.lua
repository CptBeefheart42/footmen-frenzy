-- Chemical Rage (G17 bugfix): killing a Chemical Rage Alchemist pays the normal hero bounty without extra 8d3 dice.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

local alchemist = udg_herO[1]
T.cast(alchemist, "ANcr")

T.check("Chemical Rage pays normal hero bounty without bonus dice", function()
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE),
        udg_hero_bounty_base[GetHeroLevel(alchemist)], "base gold")
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE), 0, "dice")
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE), 0, "sides")
end)
