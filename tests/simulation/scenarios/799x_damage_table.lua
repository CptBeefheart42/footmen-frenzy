-- Exercise the damage dispatch itself. Main has no Refuse Death listener to call directly.
local M = require("modes")
M.boot()
M.startPub(false, "AR")
T.advance(1)
local load, reads = LoadInteger, 0
LoadInteger = function(tbl, key, child)
    if tbl == nil and child == -40 then
        reads = reads + 1
        return 0
    end
    return load(tbl, key, child)
end
T.damage(T.unit(4, T.footman()), T.unit(1, T.footman()), 50)
T.damage(udg_herO[4], udg_herO[1], 50)
LoadInteger = load
T.check("ordinary hero and troop damage never query an absent death state table", function()
    T.eq(reads, 0, "null state reads")
end)
