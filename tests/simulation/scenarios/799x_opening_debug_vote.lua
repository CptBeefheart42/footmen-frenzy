local lobby = {}
for i = 1, 12 do lobby[i] = { name = "Seat" .. i } end
T.lobby(lobby)
T.boot()

T.advance(10)
T.chat(1, "-debug")
T.chat(1, "-debug")
T.chat(2, "-debug")
T.chat(3, "-debug")
T.check("repeated votes cannot unlock debug", function()
    T.ok(not FF_DBG_on, "only three distinct voters")
end)
T.chat(4, "-debug")
T.check("four different active humans can enable debug", function()
    T.ok(FF_DBG_on, "four votes")
end)
