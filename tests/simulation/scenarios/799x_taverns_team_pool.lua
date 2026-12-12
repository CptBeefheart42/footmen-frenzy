-- Single Draft taverns stand where RC6 put them, and a team picks only from its own pool:
--   - each team's Hero Tavern stands on its RC6 spot in the tavern area (SD_TAVERN1-4), its Carry Tavern 192 to the
--     outer side (teams 1 and 4 to the west, teams 2 and 3 to the east), the hero-selection wisp between the two on
--     the side away from the other team of its half: within the taverns' 200 reach of its own two taverns only;
--   - every player sees every team's taverns all game (the whole tavern area in sight), so they can be looked at;
--   - a player who buys a hero or Random Hero from another team's tavern gets nothing, is told why, the other team's
--     tavern sells that hero (and Random Hero) again, and the player still picks normally afterwards;
--   - a sold hero is only a choice: wherever and whenever the game sets it down (a few hundred away from the tavern,
--     or only after the sale event), the picked hero stands at its owner's base, registered, with its items.
-- Default lobby: slots 1 and 2 are team 1, slot 4 is team 2.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local function near(a, b) return math.abs(a - b) < 1 end
local spots = { gg_rct_SD_TAVERN1, gg_rct_SD_TAVERN2, gg_rct_SD_TAVERN3, gg_rct_SD_TAVERN4 }

T.check("team taverns stand on their RC6 spots", function()
    for team = 1, 2 do
        local shop, carry = Tavern_HeroShop[team], Tavern_CarryShop[team]
        T.ok(shop ~= nil and carry ~= nil, "team " .. team .. " has a Hero and a Carry Tavern")
        T.ok(near(GetUnitX(shop), GetRectCenterX(spots[team])) and near(GetUnitY(shop), GetRectCenterY(spots[team])),
            "team " .. team .. " Hero Tavern on SD_TAVERN" .. team)
        local side = team == 1 and -192 or 192
        T.ok(near(GetUnitX(carry), GetUnitX(shop) + side) and near(GetUnitY(carry), GetUnitY(shop)),
            "team " .. team .. " Carry Tavern 192 to the outer side")
    end
    local wisp = T.unitsOf(1, "eTWP")[1]
    T.ok(wisp ~= nil, "slot 1 has a hero-selection wisp")
    T.ok(near(GetUnitX(wisp), Tavern_X[1] - 96), "the wisp stands between its team's two taverns")
end)

T.check("a team's wisp reaches its own taverns only", function()
    local wisps = { [1] = T.unitsOf(1, "eTWP")[1], [2] = T.unitsOf(4, "eTWP")[1] }
    for team, wisp in pairs(wisps) do
        for other = 1, 4 do
            local x, y = GetRectCenterX(spots[other]), GetRectCenterY(spots[other])
            for _, side in ipairs({ 0, Tavern_CarrySide(other) }) do
                local d = math.sqrt((GetUnitX(wisp) - x - side) ^ 2 + (GetUnitY(wisp) - y) ^ 2)
                if other == team then
                    T.ok(d < 200, string.format("team %d's wisp %.0f from its own tavern", team, d))
                else
                    T.ok(d > 400, string.format("team %d's wisp %.0f from team %d's tavern", team, d, other))
                end
            end
        end
    end
end)

local function seesAllTaverns(slot)
    for team = 1, 4 do
        local x, y = GetRectCenterX(spots[team]), GetRectCenterY(spots[team])
        T.ok(T.sees(slot, x, y) and T.sees(slot, x + Tavern_CarrySide(team), y),
            "slot " .. slot .. " sees team " .. team .. "'s taverns")
    end
end

T.check("every player sees every team's taverns", function()
    seesAllTaverns(1)
    seesAllTaverns(4)
end)

local own = Tavern_HeroShop[1]
local hero = M.heroesIn(own)[1]
local enemy = T.unitsOf(4, "eTWP")[1]
local sold = T.buyUnit(enemy, own, hero)
T.advance(1)
T.check("another team's Hero Tavern sells nothing to slot 4", function()
    T.eq(udg_herO[4], nil, "slot 4 got no hero")
    T.ok(sold and sold.removed, "the sold unit is gone")
    T.eq(#T.unitsOf(4, hero), 0, "no " .. hero .. " for slot 4")
    T.eq(T.saw(4, "this tavern belongs to another team"), 1, "slot 4 is told why")
    T.ok(M.stocks(own, hero), "team 1's tavern still sells " .. hero)
end)

T.buyUnit(enemy, Tavern_CarryShop[1], "hTRZ")
T.advance(1)
T.check("another team's Random Hero gives slot 4 nothing", function()
    T.eq(udg_herO[4], nil, "slot 4 got no hero")
    T.eq(HeroPick_RandomLeft[1], 3, "team 1 keeps its 3 Random uses")
    T.eq(HeroPick_RandomLeft[2], 3, "team 2 keeps its 3 Random uses")
    T.ok(M.stocks(Tavern_CarryShop[1], "hTRZ"), "team 1's Carry Tavern still sells Random Hero")
end)

local enemyHero = M.heroesIn(Tavern_HeroShop[2])[1]
T.check("after the refusals slot 4 picks from its own team's tavern", function()
    T.ok(T.unitsOf(4, "eTWP")[1] ~= nil, "slot 4 still has its wisp")
    T.ok(T.buyUnit(T.unitsOf(4, "eTWP")[1], Tavern_HeroShop[2], enemyHero) ~= nil, "slot 4 buys " .. enemyHero)
    T.advance(1)
    T.ok(udg_herO[4] ~= nil and GetUnitTypeId(udg_herO[4]) == FourCC(enemyHero), "slot 4 has " .. enemyHero)
end)

local function atBase(slot, u)
    local start = GetPlayerStartLocation(T.player(slot))
    return near(GetUnitX(u), GetStartLocationX(start)) and near(GetUnitY(u), GetStartLocationY(start))
end
local function itemCount(u)
    local n = 0
    for s = 0, 5 do if UnitItemInSlot(u, s) then n = n + 1 end end
    return n
end

-- The game sets the sold hero down 300 away from the tavern (its spot taken), inside the tavern area.
local soldFar = T.buyUnit(T.unitsOf(1, "eTWP")[1], own, hero, { dx = 300 })
T.advance(1)
T.check("a hero set down 300 away from the tavern: the pick stands at the owner's base", function()
    T.ok(soldFar and soldFar.removed, "the sold unit is gone")
    T.ok(udg_herO[1] ~= nil and GetUnitTypeId(udg_herO[1]) == FourCC(hero), "slot 1 has " .. hero)
    T.ok(udg_herO[1] and atBase(1, udg_herO[1]), "at slot 1's base")
    T.ok(udg_herO[1] and itemCount(udg_herO[1]) >= 4, "with its starting items")
    T.ok(udg_tp_kill[1], "registered")
    T.eq(#T.unitsOf(1, hero), 1, "one " .. hero .. " for slot 1")
    T.ok(not M.stocks(own, hero), "team 1's taverns no longer offer " .. hero)
    T.eq(T.unitsOf(1, "eTWP")[1], nil, "slot 1's wisp is gone")
end)

-- The game reports the sale first and sets the hero down afterwards, next to the tavern.
local second = M.heroesIn(own)[1]
local soldLate = T.buyUnit(T.unitsOf(2, "eTWP")[1], own, second, { late = true, dx = -150 })
T.advance(1)
T.check("a hero set down only after the sale event: the pick stands at the owner's base", function()
    T.ok(soldLate and soldLate.removed, "the sold unit is gone")
    T.ok(udg_herO[2] ~= nil and GetUnitTypeId(udg_herO[2]) == FourCC(second), "slot 2 has " .. second)
    T.ok(udg_herO[2] and atBase(2, udg_herO[2]), "at slot 2's base")
    T.eq(#T.unitsOf(2, second), 1, "one " .. second .. " for slot 2")
end)

T.check("the taverns stay in sight after the pick", function()
    seesAllTaverns(4)
end)
