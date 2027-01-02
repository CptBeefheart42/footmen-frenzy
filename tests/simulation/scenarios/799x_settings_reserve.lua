-- "Gold I keep" and the reserve of the pool menu (-pool) are one choice: whichever was made last counts, is shown in the
-- window and is saved.
local M = require("modes")
T.putFile("ff-settings.txt", "FFS1;pool.keep=150")
M.boot(); M.pick("pro")
for _, slot in ipairs(M.activeHumans()) do M.voteProColos(slot, 10) end
T.advance(5); T.pickHeroes(); M.untilPoolOpen(); T.advance(1)
local control = FF_SC_control[FF_SO_Find("pool.keep")]

T.check("the saved reserve counts", function() T.eq(udg_pool_threshold[1], 150, "reserve") end)
M.openPool(1); T.click(1, "TRIGSTR_1683"); T.advance(0); T.click(1, "TRIGSTR_1679"); T.advance(2)
T.key(1, OSKEY_F9)
T.check("a reserve from the pool menu is the option's new value", function()
    T.eq(udg_pool_threshold[1], 500, "reserve"); T.eq(control.text, "500", "the window")
    T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=500", "the file")
end)
T.clickFrame(1, control)
for i = 0, FF_SC_ENTRIES - 1 do if FF_SC_entry[i].text == "150" then T.clickFrame(1, FF_SC_entry[i]) break end end
T.advance(2)
T.check("and back to 150 in the window", function() T.eq(udg_pool_threshold[1], 150, "reserve") end)
M.openPool(2); T.click(2, "TRIGSTR_1683"); T.advance(0); T.click(2, "TRIGSTR_1679"); T.advance(2)
T.check("another player's reserve is not this player's option", function()
    T.eq(udg_pool_threshold[2], 500, "theirs"); T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=150", "the own file")
end)
