-- The winners' scene (projects/799x/addons/49c-winners.j) opens when a game is won: the winners' heroes, the creeps they
-- still have, their tanks, and the best troops of those who got further than footmen. The result is the same as without the scene.
T.lobby()
T.boot()
T.advance(60)
T.pickHeroes()
T.advance(250)   -- past the mass: the map kills units that enter the platform, where the scene takes place

T.check("nothing of the scene is there while the game runs", function()
    T.eq(FF_WN_clock, -1.0, "clock")
    T.eq(FF_WN_count, 0, "winners")
end)

-- Slot 1 has a knight base, slot 2 never got further than footmen.
T.upgrade(udg_base[1], "h013")
T.advance(6)

-- Slot 1 has a turtle and five Priests of Protection. Slot 2 bought a priest and called a tank, and lost both. The
-- losers' golem does not matter.
T.unit(1, "n00Q")
for _ = 1, 5 do T.unit(1, "h00R") end
FF_us_Add(2, FF_US_UNIT, T.id("h00R"))
T.kill(T.summon(udg_herO[2], "hmtt"), T.unitsOf(4, T.footman())[1])
T.unit(4, "n011")
local foot = T.unitsOf(1, T.footman())[1]
for _, u in ipairs(T.unitsOf(4, T.footman())) do T.kill(u, foot) end
T.kill(T.unitsOf(4, "hbar")[1], foot)
T.advance(6)

local function cast(slot)
    local kinds, n = {}, 0
    for _, u in ipairs(T.wearing(FF_WN_army, slot)) do
        kinds[u.typeId] = (kinds[u.typeId] or 0) + 1
        n = n + 1
    end
    return kinds, n
end

T.check("the scene shows both winners, and only troops somebody in the team really had", function()
    T.ok(FF_WN_clock > 3, "the scene runs")
    T.eq(FF_WN_count, 2, "winners")
    local one, two = cast(1), cast(2)
    T.eq(one[T.id("hkni")], 36, "slot 1's knights are the army")
    T.eq(two[T.footman()], nil, "slot 2 is not shown with footmen")
    T.eq(two[T.id("u009")], nil, "no unit nobody had")
end)
T.check("creeps and tanks stand among the troops", function()
    local one, two = cast(1), cast(2)
    T.eq(one[T.id("n00Q")], 1, "the living turtle")
    T.eq(one[T.id("h00R")], 5, "all five living priests")
    T.eq(one[T.id("hmtt")], nil, "no tank for a player who never called one")
    T.eq(two[T.id("h00R")], 1, "one priest for a player who lost theirs")
    T.eq(two[T.id("hmtt")], 1, "one tank for a player who lost theirs")
end)
T.check("the map's rules for the showroom and for beaten players leave the scene alone", function()
    local there = 0
    for _, u in ipairs(T.wearing(FF_WN_cast)) do
        if u.x > 1800 then there = there + 1 end
    end
    T.eq(there, 2 + 36 + 8 + 1, "winners, troops, creeps and tanks, beaten heroes")
    T.eq(#T.wearing(FF_WN_cast), #FF_WN_cast.list, "nobody is gone")
end)
T.check("of the losers only the hero is there, dead in front of the hill", function()
    local _, n = cast(4)
    T.eq(n, 0, "units of slot 4")
    local fallen = T.wearing(FF_WN_fallen, 4)
    T.eq(#T.wearing(FF_WN_fallen), 1, "beaten heroes")
    T.eq(#fallen, 1, "in the colour of slot 4")
    T.ok(fallen[1] and fallen[1].x < FF_WN_X - 330, "in front of the hill")
end)
T.check("the result is the same as without the scene", function()
    T.eq(#T.events("gameend"), 1, "gameend")
    T.eq(#T.events("placement"), 2, "placements")
    T.ok(T.winner():find("^team1,"), "winner")
end)
T.checkFileShape()
