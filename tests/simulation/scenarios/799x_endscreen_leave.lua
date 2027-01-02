-- Who leaves the end screen, when, and with which result: the option "Leave after 10 seconds" counts for the player who
-- chose it alone, winner, loser or watcher, and the game's own record of the winner never changes. Team 2 wins.
local M = require("modes")
M.boot({ [1] = { name = "Alpha#1001" }, [2] = { name = "Bravo#1002" }, [4] = { name = "Delta#1004" }, [5] = { name = "Echo#1005" },
         [14] = { name = "Watcher#1014", observer = true } })
M.pick("pub")
for _, slot in ipairs({ 1, 2, 4, 5 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(30)
for _, slot in ipairs({ 1, 4, 14 }) do T.sync(slot, "ffset", "endscreen.show=off") end
T.advance(1)

local flags, flagPlayer = {}, MMD_FlagPlayer
function MMD_FlagPlayer(p, flag) flags[p.id + 1] = flag == MMD_FLAG_WINNER and "W" or "L"; return flagPlayer(p, flag) end
local function allFlags() local all = ""; for slot = 1, 12 do all = all .. (flags[slot] or "-") end; return all end

local killer = T.unitsOf(4, T.footman())[1]
T.kill(udg_base[1], killer); T.kill(udg_base[2], killer)
T.advance(8)
T.check("everybody sees the winners first", function()
    for _, slot in ipairs({ 1, 2, 4, 5, 14 }) do T.eq(FF_ES_page[slot - 1], 1, "page of slot " .. slot); T.eq(T.result(slot), nil, "slot " .. slot .. " is still there") end
    T.eq(allFlags(), "LLLWWWLLLLLL", "the flags name team 2")
end)
T.advance(6)
T.check("ten seconds later those who chose to leave are out, each with their result", function()
    T.eq(T.result(1), "defeat", "slot 1"); T.eq(T.result(4), "victory", "slot 4"); T.eq(T.result(14), "defeat", "the watcher")
    T.eq(T.result(2), nil, "slot 2 stays"); T.eq(T.result(5), nil, "slot 5 stays")
end)
for _, slot in ipairs({ 1, 4, 14 }) do T.leave(slot) end
T.advance(300)
T.check("the others stay as long as they like, and their pages turn", function()
    T.eq(T.result(2), nil, "slot 2"); T.eq(T.result(5), nil, "slot 5")
    T.key(2, OSKEY_RIGHT); T.advance(1); T.eq(FF_ES_page[1], 2, "page of slot 2")
end)
for _, slot in ipairs({ 5, 2 }) do T.clickFrame(slot, FF_EP_leave); T.advance(0.5); T.leave(slot); T.advance(10) end
T.check("End game gives the result, too, and the winner stays the same when everybody has left", function()
    T.eq(T.result(5), "victory", "slot 5"); T.eq(T.result(2), "defeat", "slot 2")
    T.eq(#T.events("winner"), 1, "winner rows"); T.eq(#T.events("gameend"), 1, "gameend rows")
    T.eq(allFlags(), "LLLWWWLLLLLL", "the flags"); T.eq(T.saw(1, "has made the final strike"), 1, "announced once")
end)
