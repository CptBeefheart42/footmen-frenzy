local lobby = {}
for i = 1, 12 do lobby[i] = { name = "Seat" .. i } end
T.lobby(lobby)
T.boot()

T.advance(75)
T.check("four Waveplayers Shops including one in the southwest", function()
    local count, southwest = 0, 0
    for slot = 25, 28 do
        for _, shop in ipairs(T.unitsOf(slot, "n045")) do
            count = count + 1
            if shop.x < 0 and shop.y < 0 then southwest = southwest + 1 end
        end
    end
    T.eq(count, 4, "neutral shops")
    T.eq(southwest, 1, "southwest shops")
end)
