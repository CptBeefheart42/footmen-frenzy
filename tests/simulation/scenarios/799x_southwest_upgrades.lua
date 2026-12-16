local lobby = {}
for i = 1, 12 do lobby[i] = { name = "Seat" .. i } end
T.lobby(lobby)
T.boot()

T.advance(75)
T.check("each occupied seat owns one Upgrades Shop after setup", function()
    for slot = 1, 12 do
        T.eq(#T.unitsOf(slot, "n003"), 1, "Upgrades Shops for seat " .. slot)
    end
end)
