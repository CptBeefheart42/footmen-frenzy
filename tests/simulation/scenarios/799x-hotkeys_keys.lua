-- Choosing keys on the page "Hotkeys", and using them: a key that is being chosen does none of its jobs, a key has one
-- job, and Shift does not get in the way.
local M = require("modes")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)
M.untilPoolOpen(); T.advance(2)
udg_autopoolto[1] = 2; FFP_f3Only[1] = true
T.gold(1, 1000); T.gold(2, 0)

local function mine(name) return FF_SO_mine[FF_SO_Find(name)] end
local function choose(name, key, with)
    T.clickFrame(1, FF_SC_control[FF_SO_Find(name)]); T.advance(0.5)
    T.key(1, key, with); T.advance(0.5)
end
local hero, footman = udg_herO[1], T.unit(1, T.footman(), 0, 0)
T.key(1, OSKEY_F9)
T.clickFrame(1, FF_UI_pageButton[FF_SM_hotkeys])
T.selectOnly(hero); SelectUnit(footman, true)

T.clickFrame(1, FF_SC_control[FF_SO_KEY_CLEAR]); T.advance(0.5)
T.check("nothing is selected while the player chooses a key, so the game does not use it", function()
    T.ok(not IsUnitSelected(hero, T.player(1)), "the hero"); T.ok(not IsUnitSelected(footman, T.player(1)), "the footman")
end)
T.key(1, OSKEY_F3); T.advance(0.5)
T.check("the gold key gets another job and sends no gold", function()
    T.ok(T.gold(2) < 500, "slot 2 has " .. T.gold(2)); T.eq(mine("key.clear"), "F3", "clears the messages"); T.eq(mine("key.pool"), "none", "sends gold")
end)
T.check("then the selection is back", function()
    T.ok(IsUnitSelected(hero, T.player(1)), "the hero"); T.ok(IsUnitSelected(footman, T.player(1)), "the footman")
end)

choose("key.clear", OSKEY_BACKSPACE)
choose("key.pool", OSKEY_F2)
T.check("the key for the messages sends gold", function() T.eq(mine("key.pool"), "F2", "gold"); T.eq(mine("key.clear"), "none", "messages") end)
choose("key.clear", OSKEY_BACKSPACE)
T.check("the standard key that Backspace gives back has one job as well", function()
    T.eq(mine("key.clear"), "F2", "messages"); T.eq(mine("key.pool"), "none", "gold")
end)
T.clickFrame(1, FF_SC_control[FF_SO_KEY_CLEAR]); T.key(1, OSKEY_ESCAPE); T.advance(0.5)
T.check("Esc changes nothing", function() T.eq(mine("key.clear"), "F2", "messages") end)

choose("key.pool", OSKEY_G)
choose("hero.skill1", OSKEY_Q)
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 } })
T.key(1, OSKEY_F9); T.selectOnly(hero); T.advance(2)
T.key(1, OSKEY_Q); T.key(1, OSKEY_Q, "shift"); T.key(1, OSKEY_Q)
T.check("a skill key works with Shift, and again after it", function() T.eq(#T.forcedKeys(), 3, "uses") end)
T.key(1, OSKEY_G); T.advance(1)
T.check("the new gold key sends the gold", function() T.ok(T.gold(2) >= 900, "slot 2 has " .. T.gold(2)) end)

T.key(1, OSKEY_F9)
T.clickFrame(1, FF_UI_pageButton[FF_SM_hotkeys])
choose("hero.skill2", OSKEY_W)
T.key(1, OSKEY_F9); T.selectOnly(hero); T.key(1, OSKEY_W)
T.check("the key of a skill the hero has not learned does nothing", function() T.eq(#T.forcedKeys(), 3, "uses") end)
