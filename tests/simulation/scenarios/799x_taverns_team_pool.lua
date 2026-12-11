-- Single Draft taverns stand where RC6 put them, and a team picks only from its own pool:
--   - each team's Hero Tavern stands on its RC6 spot in the tavern area (SD_TAVERN1-4), its Carry Tavern 192 to the
--     outer side (teams 1 and 4 to the west, teams 2 and 3 to the east), the hero-selection wisp between the two on
--     the side away from the other team of its half: within the taverns' 200 reach of its own two taverns only;
--   - a hero that comes out of a tavern is held until the sale is accepted, even when the game sets it down a few
--     hundred away from the tavern;
--   - a player who buys a hero or Random Hero from another team's tavern gets nothing, is told why, and the other
--     team's tavern sells that hero (and Random Hero) again.
-- Default lobby: slots 1 and 2 are team 1, slot 4 is team 2.
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local function near(a, b) return math.abs(a - b) < 1 end

T.check("team taverns stand on their RC6 spots", function()
    for team, rect in ipairs({ gg_rct_SD_TAVERN1, gg_rct_SD_TAVERN2 }) do
        local shop, carry = DraftShop[team], DraftCarry[team]
        T.ok(shop ~= nil and carry ~= nil, "team " .. team .. " has a Hero and a Carry Tavern")
        T.ok(near(GetUnitX(shop), GetRectCenterX(rect)) and near(GetUnitY(shop), GetRectCenterY(rect)),
            "team " .. team .. " Hero Tavern on SD_TAVERN" .. team)
        local side = team == 1 and -192 or 192
        T.ok(near(GetUnitX(carry), GetUnitX(shop) + side) and near(GetUnitY(carry), GetUnitY(shop)),
            "team " .. team .. " Carry Tavern 192 to the outer side")
    end
    local wisp = T.unitsOf(1, "eTWP")[1]
    T.ok(wisp ~= nil, "slot 1 has a hero-selection wisp")
    T.ok(near(GetUnitX(wisp), DraftX[1] - 96), "the wisp stands between its team's two taverns")
end)

T.check("a team's wisp reaches its own taverns only", function()
    local wisps = { [1] = T.unitsOf(1, "eTWP")[1], [2] = T.unitsOf(4, "eTWP")[1] }
    for team, wisp in pairs(wisps) do
        for other = 1, 4 do
            local spot = ({ gg_rct_SD_TAVERN1, gg_rct_SD_TAVERN2, gg_rct_SD_TAVERN3, gg_rct_SD_TAVERN4 })[other]
            local x, y = GetRectCenterX(spot), GetRectCenterY(spot)
            for _, side in ipairs({ 0, DraftCarryOffset(other) }) do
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

T.check("a hero set down 300 from a tavern that offers it is held, not made a player's hero", function()
    local id = M.heroesIn(DraftShop[1])[1]
    local u = CreateUnit(Player(0), FourCC(id), GetUnitX(DraftShop[1]) + 300, GetUnitY(DraftShop[1]), 0)
    T.ok(DraftHolds(u), "DraftHolds")
    RemoveUnit(u)
    T.eq(udg_herO[1], nil, "slot 1 has no hero")
end)

local own = DraftShop[1]
local hero = M.heroesIn(own)[1]
local enemy = T.unitsOf(4, "eTWP")[1]
T.buyUnit(enemy, own, hero)
T.advance(1)
T.check("another team's Hero Tavern sells nothing to slot 4", function()
    T.eq(udg_herO[4], nil, "slot 4 got no hero")
    T.eq(#T.unitsOf(4, hero), 0, "no " .. hero .. " for slot 4")
    T.eq(T.saw(4, "this tavern belongs to another team"), 1, "slot 4 is told why")
    T.ok(M.stocks(own, hero), "team 1's tavern still sells " .. hero)
end)

T.buyUnit(enemy, DraftCarry[1], "hTRZ")
T.advance(1)
T.check("another team's Random Hero gives slot 4 nothing", function()
    T.eq(udg_herO[4], nil, "slot 4 got no hero")
    T.eq(T66_RandomLeft[1], 3, "team 1 keeps its 3 Random uses")
    T.ok(M.stocks(DraftCarry[1], "hTRZ"), "team 1's Carry Tavern still sells Random Hero")
end)

T.check("slot 1 still picks from its own team's tavern", function()
    T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], own, hero) ~= nil, "slot 1 buys " .. hero)
    T.advance(1)
    T.ok(udg_herO[1] ~= nil, "slot 1 has a hero")
end)
