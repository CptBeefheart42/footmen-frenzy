-- Expohate's ultimate No Pool/No Share ('A07Q') summons a random creep of the creep shops. It never summons what the
-- Altar of Legends sells: Granite Golem, Night Terror and Altar of the Gods.
--
-- The scenario casts the ultimate once for every number its roll can give, at every rank.
local LEGENDS = { n00U = "Granite Golem", n01P = "Night Terror", o00B = "Altar of the Gods" }
local RANKS = 3
local DUMMY = "h01K"    -- the helper unit that slows Expohate

T.lobby()
T.boot()
T.advance(20)
local hero = T.unit(1, "H01U")

--- Casts the ultimate with every random number forced to `n`; returns the codes of the summoned units and the highest
--- number the skill may roll.
local function summon(n)
    local before, highest = {}, nil
    for _, u in ipairs(T.unitsOf(1)) do before[u] = true end
    local random = GetRandomInt
    GetRandomInt = function(_, high) highest = high; return math.min(n, high) end
    T.cast(hero, "A07Q")
    GetRandomInt = random
    local codes = {}
    for _, u in ipairs(T.unitsOf(1)) do
        local code = T.str(u.typeId)
        if not before[u] and code ~= DUMMY then codes[#codes + 1] = code end
    end
    return codes, highest
end

for rank = 1, RANKS do
    T.learn(hero, "A07Q")
    T.check("rank " .. rank .. " summons one creep on every roll, never one of the Altar of Legends", function()
        local n, highest = 0, 0
        while n <= highest do
            local codes
            codes, highest = summon(n)
            T.eq(#codes, 1, "units summoned on roll " .. n)
            T.ok(not LEGENDS[codes[1]], "roll " .. n .. " summons " .. tostring(LEGENDS[codes[1]]))
            n = n + 1
        end
        T.ok(n > 1, "the skill rolls a random number")
    end)
end
