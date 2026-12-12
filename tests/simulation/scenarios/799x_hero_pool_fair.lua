-- Single Draft deals the teams' pools fairly: each category's heroes in play are shuffled (Fisher-Yates) and dealt to
-- the teams in a shuffled order, so every team has the same chance at every hero, whichever team comes first, and no
-- hero is in two teams' pools. 2000 deals of the real roster: each (category, team) count must fit a uniform draw
-- (chi-square), and the first team must not be favoured (the bias Blizzard's GetRandomSubGroup gives).
local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)

local DEALS = 2000
local function deal()
    for team = 1, 4 do HeroPick_PoolSize[team] = 0 end
    HeroPick_DealPools()
end

-- The heroes in play per category, as the core sees them.
local heroes = {}
for i = 1, udg_total_hero_count do
    local id = udg_hero_type[i]
    local category = HeroPick_Category(id)
    if HeroPick_InPlay(id) then
        heroes[category] = heroes[category] or {}
        table.insert(heroes[category], id)
    end
end

local count = {}   -- count[category][team][id]
local duplicates, sizes = 0, {}
for _ = 1, DEALS do
    deal()
    local seen = {}
    for team = 1, 4 do
        sizes[HeroPick_PoolSize[team]] = true
        for i = 1, HeroPick_PoolSize[team] do
            local id = HeroPick_PoolHero(team, i)
            if seen[id] then duplicates = duplicates + 1 end
            seen[id] = true
            local category = HeroPick_Category(id)
            count[category] = count[category] or {}
            count[category][team] = count[category][team] or {}
            count[category][team][id] = (count[category][team][id] or 0) + 1
        end
    end
end

T.check("every deal gives each team one hero of each category, no hero to two teams", function()
    T.eq(duplicates, 0, "heroes in two pools")
    for category = 1, 18 do
        T.ok(heroes[category] and #heroes[category] >= 4, "category " .. category .. " has a hero for every team")
    end
    for size in pairs(sizes) do T.eq(size, 18, "pool size") end
end)

-- Chi-square of one team's draws in one category against a uniform draw over the category's n heroes. The bound is
-- far above the 99.9 % point for n - 1 degrees of freedom (at most 6 here: 22.5), and far below what the old drawing
-- gave (team 1 drew a category's last-listed hero 40 % of the time from six).
local function chiSquare(category, team)
    local n = #heroes[category]
    local expected = DEALS / n
    local sum = 0
    for _, id in ipairs(heroes[category]) do
        local got = (count[category][team] or {})[id] or 0
        sum = sum + (got - expected) ^ 2 / expected
    end
    return sum, n - 1
end

T.check("each team's draws per category are uniform (chi-square)", function()
    for category = 1, 18 do
        for team = 1, 4 do
            local chi, df = chiSquare(category, team)
            T.ok(chi < 30, string.format("category %d team %d: chi-square %.1f, df %d", category, team, chi, df))
        end
    end
end)

T.check("no team is favoured for any hero", function()
    for category = 1, 18 do
        local n = #heroes[category]
        for _, id in ipairs(heroes[category]) do
            for team = 1, 4 do
                local share = ((count[category][team] or {})[id] or 0) / DEALS
                T.ok(math.abs(share - 1 / n) < 0.05, string.format("%s to team %d: %.3f of deals, uniform %.3f", T.str(id), team, share, 1 / n))
            end
        end
    end
end)
