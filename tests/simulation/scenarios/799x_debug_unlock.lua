-- Debug mode opens all techs and fills all shops for everybody, from the moment it is switched on.
T.lobby({ [1] = { name = "Tester#30001" }, [2] = { name = "Helper#30002" } })
T.boot()
T.advance(5)

local TIERS = { "R00D", "R00G", "R00E" }
local function open(slot, tech) return GetPlayerTechCount(Player(slot - 1), T.id(tech), true) end
local function stock(shop, good) return (T.shop(shop).stock or {})[T.id(good)] end

T.check("without debug mode techs and shops wait for their time", function()
    for _, tech in ipairs(TIERS) do T.eq(open(1, tech), 0, tech) end
    T.eq(stock("n02N", "I00G"), nil, "tank token")
end)

T.chat(1, "-debug")
T.advance(1)
T.check("every shop is full at once", function()
    T.eq(stock("n02N", "I00G").current, 5, "tank token")
    T.eq(stock("n012", "I006").current, 5, "last item of a shop with creeps")
    T.eq(stock("n012", "o00B").current, 5, "last creep of a shop with items")
    T.eq(stock("n00R", "n00Q").current, 5, "turtle")
end)

T.advance(60)
T.check("all techs are open once the game has started, long before their time", function()
    for slot = 1, 2 do
        for _, tech in ipairs(TIERS) do T.eq(open(slot, tech), 1, tech .. " of slot " .. slot) end
        T.eq(open(slot, "R00F"), 1, "Overdrive of slot " .. slot)
        T.eq(open(slot, "R00O"), 1, "Summoner Mastery 4 of slot " .. slot)
    end
    T.ok(udg_TurtleLevel, "the turtle's second level")
end)
