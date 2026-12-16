-- The attacking team must not lose gold to a computer or a dead base.
local M = require("modes")
local lobby = T.defaultLobby()
lobby[3] = { name = "Computer", computer = true }
T.lobby(lobby, 1)
T.boot()
T.advance(2)
M.startPro()
T.advance(10)
T.pickHeroes()
T.advance(5)

T.gold(1, 0)
T.gold(2, 0)
T.gold(3, 1921)
local first = FF_st_kothGold[1]
local second = FF_st_kothGold[2]
local bot = FF_st_kothGold[3]
local team = udg_teamnumber[1]
T.check("a computer is never a third recipient, even with a live base", function()
    T.ok(FF_UnitAlive(udg_base[3]), "the computer starts with a living base")
    T.eq(TG_Count(team, 0), 2, "two humans")
    T.eq(TG_Hill(team, 9), 10, "9 gold rounds to 5 each")
    T.eq(T.gold(1), 5, "first ally")
    T.eq(T.gold(2), 5, "second ally")
    T.eq(T.gold(3), 1921, "computer excluded")
    T.eq(FF_st_kothGold[1] - first, 5, "first credit counted once")
    T.eq(FF_st_kothGold[2] - second, 5, "second credit counted once")
    T.eq(FF_st_kothGold[3] - bot, 0, "no computer credit")
end)

local sent, received = FF_st_inhOut[3], FF_st_inhIn[1] + FF_st_inhIn[2]
for i = 1, 32 do T.unit(3, T.footman()) end
T.kill(udg_base[3], T.unit(4, T.footman()))
T.check("a computer base pays once before its troops are cleared", function()
    T.eq(T.gold(1), 965, "first ally gets 960")
    T.eq(T.gold(2), 966, "second ally gets 961")
    T.eq(T.gold(3), 0, "computer paid in full")
    T.eq(FF_st_inhOut[3] - sent, 1921, "debited once")
    T.eq(FF_st_inhIn[1] + FF_st_inhIn[2] - received, 1921, "credited once")
    T.eq(TG_Inherit(3, true, true), 0, "no second collection")
    T.ok(TG_Size >= 32, "pending cleanup after payment")
end)
T.advance(2)
T.check("cleanup finishes and a departed player stops sharing", function()
    T.eq(TG_Size, 0, "all batches drained")
    T.eq(TG_Count(team, 0), 2, "dead base excluded")
    T.leave(2)
    T.eq(TG_Count(team, 0), 1, "leaver excluded with a living base")
    local before = T.gold(1)
    T.eq(TG_Hill(team, 9), 9, "one recipient")
    T.eq(T.gold(1) - before, 9, "all nine to the remaining player")
    T.eq(TG_Hill(4, 9), 0, "no recipients")
end)
