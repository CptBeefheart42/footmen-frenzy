-- Chemical Rage: killing that Alchemist pays the hero bounty of its level plus 8 dice of 3 gold.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

local alchemist = udg_herO[1]
T.cast(alchemist, "ANcr")

T.check("Chemical Rage adds the bonus dice to the Alchemist's bounty", function()
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE),
        udg_hero_bounty_base[GetHeroLevel(alchemist)], "base gold")
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE), 8, "dice")
    T.eq(BlzGetUnitIntegerField(alchemist, UNIT_IF_GOLD_BOUNTY_AWARDED_SIDES_PER_DIE), 3, "sides")
end)
