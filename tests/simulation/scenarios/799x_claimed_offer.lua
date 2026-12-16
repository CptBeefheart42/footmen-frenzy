local M = require("modes")
M.boot()
M.startPub(true, "SD")
M.untilStarted(12)
T.advance(1)
T.check("a stale draft offer cannot redraw an opponent's current hero", function()
    local id = HeroPick_PoolHero(1, 1)
    T.ok(HeroPick_Drawable(1, id), "initial offer")
    local enemy = HeroPick_Grant(4, id)
    T.ok(enemy ~= nil and HeroPick_HeroOf(4) == id, "registered outside the team")
    T.ok(not HeroPick_Drawable(1, id), "taken hero excluded")
    local count, uses = HeroPick_PoolSize[1], HeroPick_RandomLeft[1]
    HeroPick_PoolSize[1] = 1
    T.eq(HeroPick_Draw(1), 0, "no fallback outside pool")
    T.ok(HeroPick_RandomRefusal(1) ~= "", "empty draw refused")
    T.eq(HeroPick_RandomLeft[1], uses, "charge retained")
    udg_mode_mirror = true
    T.ok(HeroPick_Drawable(1, id), "mirror teams can still share their offers")
    udg_mode_mirror = false
    HeroPick_PoolSize[1] = count
end)
