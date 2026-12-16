local M = require("modes")
local lobby = {}
for i = 1, 12 do lobby[i] = {name = "Seat"..i} end
M.boot(lobby)
SetRandomSeed(6)
M.startPub(false, "AR")
T.advance(1)
local function verify()
    local seen = {}
    for seat = 1, 12 do
        local id = HeroPick_HeroOf(seat)
        T.ok(id ~= 0 and not seen[id] and HeroPick_InPlay(id), "unique hero at "..seat)
        seen[id] = true
    end
    for team = 1, 4 do
        for _,kind in ipairs({HeroPick_KIND_SUPPORT, HeroPick_KIND_TRANSMUTE, HeroPick_KIND_CARRY}) do
            T.ok(HeroPick_TeamKindCount(team, kind) <= 1, "team "..team.." kind "..kind)
        end
    end
end
T.check("initial twelve picks obey the team's limits", verify)
local old, uses = HeroPick_HeroOf(1), HeroPick_RandomLeft[1]
T.check("the outgoing hero alone is not a valid redraw", function()
    local size, first = udg_total_hero_count, udg_hero_type[1]
    udg_total_hero_count, udg_hero_type[1] = 1, old
    local hero = udg_herO[1]
    T.chat(1, "-repick")
    udg_total_hero_count, udg_hero_type[1] = size, first
    T.eq(udg_herO[1], hero, "same live unit")
    T.ok(not udg_repicked[1] and not hero.removed, "repick unspent")
end)
T.check("repick once with a different hero and keep the team limits", function()
    T.chat(1, "-repick")
    local new = HeroPick_HeroOf(1)
    T.ok(new ~= old and udg_repicked[1], "new hero type")
    T.chat(1, "-repick")
    T.eq(HeroPick_HeroOf(1), new, "second repick blocked")
    T.eq(HeroPick_RandomLeft[1], uses, "SD charges")
    verify()
end)
