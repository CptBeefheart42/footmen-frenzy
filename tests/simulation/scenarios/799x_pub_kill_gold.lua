-- Public kill gold: a hero far ahead of the victim's team is paid the unit's full bounty, footmen included.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

local killer = T.unit(1, T.footman())
local hero = udg_herO[1]
hero.level = 12

local function goldFor(bounty)
    local victim = T.unit(4, T.footman())
    BlzSetUnitIntegerField(victim, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE, bounty)
    BlzSetUnitIntegerField(victim, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE, 0)
    local before = T.gold(1)
    T.kill(victim, killer)
    return T.gold(1) - before
end

T.check("a level 12 hero is paid the full footman bounty", function()
    T.ok(P80_Running, "Public games pay kill gold through the map's own handler")
    T.eq(goldFor(25), 25, "gold for one footman")
end)
