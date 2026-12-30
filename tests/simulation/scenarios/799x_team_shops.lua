-- Every team can buy the same things: the same shops stand in all four base corners, every one of the 12 players owns an
-- Upgrades Shop there, and Overdrive researched by any player reaches the bases of the whole team.
T.lobby((function()
    local lobby = {}
    for slot = 1, 12 do lobby[slot] = { name = "Player" .. slot .. "#" .. 1000 + slot } end
    return lobby
end)(), 1)
T.boot()
T.advance(12)

local OVERDRIVE, OVERDRIVE_BUTTON = "R009", "A082"
-- the corner of each team's base, by the sign of x and y
local CORNER = { { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } }

--- The shops (by type; "dumi" is the map's invisible helper unit) in team `team`'s base corner, as "code=count ..." text.
local function shopsOf(team)
    local count = {}
    for _, u in ipairs(T.unitsOf(PLAYER_NEUTRAL_PASSIVE + 1)) do
        local x, y = GetUnitX(u) * CORNER[team][1], GetUnitY(u) * CORNER[team][2]
        local code = T.str(GetUnitTypeId(u))
        if x > 2400 and y > 2300 and code ~= "dumi" then
            count[code] = (count[code] or 0) + 1
        end
    end
    local out = {}
    for code, n in pairs(count) do out[#out + 1] = code .. "=" .. n end
    table.sort(out)
    return table.concat(out, " ")
end

T.check("the same shops in every base corner", function()
    local first = shopsOf(1)
    T.ok(first:find("n045=1", 1, true) and first:find("n046=1", 1, true), "team 1's shops: " .. first)
    for team = 2, 4 do T.eq(shopsOf(team), first, "team " .. team) end
end)

for slot = 1, 12 do
    T.check("slot " .. slot .. " owns an Upgrades Shop in its corner", function()
        local shops, team = T.unitsOf(slot, "n003"), udg_teamnumber[slot]
        T.eq(#shops, 1, "Upgrades Shops")
        T.ok(shops[1] and GetUnitX(shops[1]) * CORNER[team][1] > 2400, "east or west")
        T.ok(shops[1] and GetUnitY(shops[1]) * CORNER[team][2] > 2300, "north or south")
    end)
end

for team = 1, 4 do
    T.check("team " .. team .. ": Overdrive researched by its second player reaches all three bases", function()
        local buyer = team * 3 - 1
        T.research(T.unitsOf(buyer, "n003")[1], OVERDRIVE)
        T.advance(0.5)
        for slot = team * 3 - 2, team * 3 do
            T.ok(GetUnitAbilityLevel(udg_base[slot], FourCC(OVERDRIVE_BUTTON)) > 0, "slot " .. slot .. "'s base")
        end
    end)
end
