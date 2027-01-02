-- Legacy FF799X_Hotkeys.pld migration: a player with only pre-7.10.0 files (no ff-config.txt) gets their saved
-- skill and item hotkeys immediately on boot.
local M = require("modes")
-- K1: skill1=Q(081), skill2=W(087), skill3=E(069), item5=Num5(101), item6=Alt-Q(337)
T.putFile("FF799X_Hotkeys.pld", "K1081087069000000000000000101337")
T.putFile("FFR_Zoom.txt", "2400")
M.boot(); M.pick("pub")
for _, slot in ipairs({ 1, 2, 4 }) do M.votePool(slot, true); M.voteHero(slot, "AP") end
T.advance(5); T.pickHeroes(); T.advance(5)

local hero = udg_herO[1]
T.abilities(hero, { { code = "AHhb", x = 0, y = 2 }, { code = "AHds", x = 1, y = 2 } })
T.advance(2)
T.selectOnly(hero)

T.check("legacy FF799X_Hotkeys.pld loads and works immediately without ff-config.txt", function()
    local before = #T.forcedKeys()
    T.key(1, OSKEY_Q)
    T.key(1, OSKEY_W)
    T.eq(#T.forcedKeys() - before, 2, "both migrated skill keys fired")
    T.eq(T.forcedKeys()[#T.forcedKeys() - 1], "Z", "migrated Q -> Z")
    T.eq(T.forcedKeys()[#T.forcedKeys()], "X", "migrated W -> X")
end)
