-- "-help" and "-guided" open the same menu for every player, the last one of team 4 included.
local lobby = {}
for slot = 1, 12 do lobby[slot] = { name = "P" .. slot .. "#1" } end
T.lobby(lobby, 1)
T.boot()
T.advance(60)
T.check("every player gets the help menu", function()
    for slot = 1, 12 do
        for _, command in ipairs({ "-help", "-guided" }) do
            T.eq(#T.buttons(slot), 0, "slot " .. slot .. " has no open question")
            T.chat(slot, command); T.advance(0)
            local shown = T.buttons(slot)
            T.eq(#shown, 2, "slot " .. slot .. " typed " .. command)
            T.click(slot, shown[#shown]); T.advance(0.5)
        end
    end
end)
