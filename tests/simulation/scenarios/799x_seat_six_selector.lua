local lobby = {}
for i = 1, 12 do lobby[i] = { name = "Seat" .. i } end
T.lobby(lobby)
T.boot()

T.check("seat six has its selector during mode selection", function()
    T.eq(#T.unitsOf(6, "h01G"), 1, "initial selector")
end)
T.advance(40)
T.check("the seat six selector clears when selection ends", function()
    T.eq(#T.unitsOf(6, "h01G"), 0, "leftover selector")
end)
