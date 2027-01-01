-- The camera zoom a player chooses is saved on their own computer: <zoom>|<hero keys>. The game only takes file names
-- with an ending, and so does the simulation (engine/preload.lua).
T.boot()
T.advance(3)

T.check("the chosen zoom is saved in ff-config.txt", function()
    T.chat(1, "-zoom 2500")
    T.advance(3)
    local text = table.concat(T.file("ff-config.txt") or {})
    T.ok(text:find('"-2500|', 1, true), "the file holds the zoom: " .. text)
end)
