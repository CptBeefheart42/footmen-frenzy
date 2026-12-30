-- Single Draft with a full lobby: every one of the 12 players can pick a hero.
--   - every player has a wisp on a spot of its own, close to its team's Hero and Carry Tavern (which sell only to a unit
--     within 200) and out of reach of every other team's taverns;
--   - each team's second player gets a Carry from the Carry Tavern, the other two a hero from the Hero Tavern.
-- The simulator does not know the taverns' reach; e2e `hero_taverns` proves the purchases in the real game.
local M = require("modes")
local lobby = {}
for slot = 1, 12 do lobby[slot] = { name = "Player" .. slot .. "#" .. 1000 + slot } end
M.boot(lobby)
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local spots = { gg_rct_SD_TAVERN1, gg_rct_SD_TAVERN2, gg_rct_SD_TAVERN3, gg_rct_SD_TAVERN4 }

T.check("every player's wisp stands still within reach of its own taverns only, on a spot of its own", function()
    local taken = {}
    for slot = 1, 12 do
        local wisp, team = T.unitsOf(slot, "eTWP")[1], udg_teamnumber[slot]
        T.ok(wisp ~= nil, "slot " .. slot .. " has a hero-selection wisp")
        local at = string.format("%.0f/%.0f", GetUnitX(wisp), GetUnitY(wisp))
        T.ok(not taken[at], "slot " .. slot .. " shares the spot " .. at)
        taken[at] = true
        for other = 1, 4 do
            local x, y = GetRectCenterX(spots[other]), GetRectCenterY(spots[other])
            for _, side in ipairs({ 0, Tavern_CarrySide(other) }) do
                local d = math.sqrt((GetUnitX(wisp) - x - side) ^ 2 + (GetUnitY(wisp) - y) ^ 2)
                if other == team then
                    T.ok(d < 130, string.format("slot %d's wisp %.0f from its own tavern", slot, d))
                else
                    T.ok(d > 350, string.format("slot %d's wisp %.0f from team %d's tavern", slot, d, other))
                end
            end
        end
    end
end)

--- A hero team `team` may pick now: a Carry, or one without a team limit.
local function heroFor(team, carry)
    for i = 1, HeroPick_PoolSize[team] do
        local id = HeroPick_PoolHero(team, i)
        local fits = carry and HeroPick_IsCarry(id) or not carry and HeroPick_KindOf(id) == HeroPick_KIND_NONE
        if fits and HeroPick_Available(team, id) then return id end
    end
end

for slot = 1, 12 do
    T.check("slot " .. slot .. " picks a hero", function()
        local team, carry = udg_teamnumber[slot], slot % 3 == 2
        local id = heroFor(team, carry)
        T.ok(id ~= nil, "a hero to pick is in the team's pool")
        T.buyUnit(T.unitsOf(slot, "eTWP")[1], carry and Tavern_CarryShop[team] or Tavern_HeroShop[team], id)
        T.advance(1)
        T.ok(udg_herO[slot] ~= nil and GetUnitTypeId(udg_herO[slot]) == id, "the hero bought is the player's hero")
    end)
end
