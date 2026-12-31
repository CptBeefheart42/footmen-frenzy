-- Level-4 catch-up XP (both maps): once the first hero hits level 4, all heroes still below level 4 get 200% XP
-- until they themselves reach level 4 — another hero hitting level 5 must not cancel their catch-up bonus, and
-- each player must return to 100% as soon as their own hero reaches level 4.
local M = require("modes")
M.boot()
if T.map == "799x" then
    M.startPub(true, "SD")
    M.untilStarted(12)
else
    M.pick("normal")
    M.untilStarted(20)
end
T.advance(2)
T.pickHeroes()
T.advance(1)

local s1, s2, s3 = 1, T.map == "799x" and 2 or 5, T.map == "799x" and 4 or 8
local function xpRate(slot) return GetPlayerHandicapXPBJ(T.player(slot)) end

SetHeroLevel(udg_herO[s1], 3, false)
T.advance(0)
T.check("below level 4: everyone starts at 100% XP", function()
    T.eq(xpRate(s1), 100.0, "slot " .. s1 .. " at level 3")
    T.eq(xpRate(s2), 100.0, "slot " .. s2 .. " at level 1")
    T.eq(xpRate(s3), 100.0, "slot " .. s3 .. " at level 1")
end)

SetHeroLevel(udg_herO[s1], 4, false)
T.advance(0)
T.check("first hero hits level 4: lagging heroes get 200% XP, leader stays at 100%", function()
    T.eq(xpRate(s1), 100.0, "leader at level 4")
    T.eq(xpRate(s2), 200.0, "slot " .. s2 .. " below level 4")
    T.eq(xpRate(s3), 200.0, "slot " .. s3 .. " below level 4")
end)

SetHeroLevel(udg_herO[s1], 5, false)
T.advance(0)
T.check("leader hitting level 5 does not cancel 200% XP for heroes still below level 4", function()
    T.eq(xpRate(s1), 100.0, "leader at level 5")
    T.eq(xpRate(s2), 200.0, "slot " .. s2 .. " still gets 200% XP")
    T.eq(xpRate(s3), 200.0, "slot " .. s3 .. " still gets 200% XP")
end)

SetHeroLevel(udg_herO[s2], 3, false)
T.advance(0)
T.check("lagging hero leveling to 3 keeps 200% XP", function()
    T.eq(xpRate(s2), 200.0, "slot " .. s2 .. " at level 3")
    T.eq(xpRate(s3), 200.0, "slot " .. s3 .. " at level 1")
end)

SetHeroLevel(udg_herO[s2], 4, false)
T.advance(0)
T.check("second hero reaching level 4 returns to 100% XP while third keeps 200%", function()
    T.eq(xpRate(s1), 100.0, "leader stays 100%")
    T.eq(xpRate(s2), 100.0, "slot " .. s2 .. " back to 100% at level 4")
    T.eq(xpRate(s3), 200.0, "slot " .. s3 .. " still gets 200% XP")
end)

SetHeroLevel(udg_herO[s3], 4, false)
T.advance(0)
T.check("third hero reaching level 4 returns to 100% XP", function()
    T.eq(xpRate(s3), 100.0, "slot " .. s3 .. " back to 100% at level 4")
end)

T.flush()
