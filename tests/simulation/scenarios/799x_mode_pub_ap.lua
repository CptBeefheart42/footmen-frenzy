-- Public with All Pick voted (fast-track early-finish): AP taverns sell heroes, No-Pool default + PBI active.
local M = require("modes")
M.boot()
M.startPub(false, "AP")
local gold = T.gold(1)

M.checkStart(gold, 100)
M.checkTaverns("AP")
T.advance(20)
T.flush()
M.checkModes({ sel = 2, pub = 1, inhouse = 0, pro = 0 })
