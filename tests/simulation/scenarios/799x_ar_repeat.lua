-- With the original full 90-hero roster these seeds used to redraw Dragon Tamer.
local M = require("modes")
local lobby = {}
for seat=1,12 do lobby[seat]={name="Seat"..seat} end
M.boot(lobby)
SetRandomSeed(6)
M.startPub(false,"AR")
T.advance(1)
local old = HeroPick_HeroOf(1)
SetRandomSeed(119)
T.chat(1,"-repick")
T.check("a full-roster repick cannot spend its use on the outgoing type", function()
    T.ok(udg_repicked[1] and old ~= 0, "one use")
    T.ok(HeroPick_HeroOf(1) ~= 0 and HeroPick_HeroOf(1) ~= old, "different type")
end)
