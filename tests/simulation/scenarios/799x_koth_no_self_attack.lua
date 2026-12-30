-- KOTH hill ownership: while a team holds the hill, the hill belongs to the capturing player
-- req: REQ-KOTH-001
-- (so its armor-debuff aura only affects the holding team, enemies auto-acquire it, and
-- the holding team & its allies cannot attack or splash-kill it), while enemies can attack it freely.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(265) -- KOTH spawns after udg_KOTH_Start_Delay (260 s)

local function stoppedCount(u)
    local n = 0
    for _, o in ipairs(u.orders or {}) do
        if o == "stop" then n = n + 1 end
    end
    return n
end

local hill = udg_KOTH_Hill
local t1 = udg_herO[1]
local t1Ally = udg_herO[2]
local t2 = udg_herO[4]

T.check("while the hill is neutral, any player can attack it", function()
    T.ok(hill ~= nil, "KOTH hill exists")
    T.eq(GetOwningPlayer(hill), Player(PLAYER_NEUTRAL_PASSIVE), "starting hill is neutral passive")
    T.attack(t1, hill)
    T.eq(stoppedCount(t1), 0, "team 1 allowed on neutral hill")
    T.attack(t2, hill)
    T.eq(stoppedCount(t2), 0, "team 2 allowed on neutral hill")
end)

-- Team 1 captures the hill.
T.kill(hill, t1)
T.advance(5) -- wait past the 3 s capture invulnerability
hill = udg_KOTH_Hill

T.check("once team 1 holds the hill, team 1 owns it and cannot attack it", function()
    T.eq(udg_KOTH_Team_Number, 1, "team 1 holds the hill")
    T.eq(GetOwningPlayer(hill), Player(0), "captured hill is owned by capturing player, not Neutral Passive")
    T.attack(t1, hill)
    T.eq(stoppedCount(t1), 1, "holder stopped from attacking own hill")
    T.attack(t1Ally, hill)
    T.eq(stoppedCount(t1Ally), 1, "holding team's ally stopped from attacking own hill")
    T.attack(t2, hill)
    T.eq(stoppedCount(t2), 0, "enemy team still allowed to attack the hill")
end)
