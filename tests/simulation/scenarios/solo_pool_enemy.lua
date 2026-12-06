-- A stale or invalid autopool recipient must never receive Solo gold.
T.lobby()
T.boot()
T.advance(20)
T.gold(1, 350)
local enemy = 5
local before = T.gold(enemy)
udg_autopoolto[1] = enemy
Trig_autopool_time_Actions()
T.check("Solo refuses a transfer to an enemy", function()
    T.eq(T.gold(1), 350, "sender kept the gold")
    T.eq(T.gold(enemy), before, "enemy received nothing")
end)
