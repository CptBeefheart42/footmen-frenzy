local M = require("modes")
M.boot()
M.startPro()
T.advance(10)
T.pickHeroes()
Trig_KOTH_Setup_Actions()
T.check("the four hills follow the 15 minute cadence from first spawn", function()
    T.eq(TimerGetRemaining(udg_KOTH_Second_Hill_Timer), 900, "second")
    T.eq(TimerGetRemaining(udg_KOTH_Third_Hill_Timer), 1800, "third")
    T.eq(TimerGetRemaining(udg_KOTH_Fourth_Hill_Timer), 2700, "fourth")
end)
-- Fire the registered timers in order without simulating a 45 minute match.
for i, timer in ipairs({udg_KOTH_Second_Hill_Timer, udg_KOTH_Third_Hill_Timer, udg_KOTH_Fourth_Hill_Timer}) do
    TimerStart(timer, 0.1, false, nil)
    T.advance(0.2)
    T.check("correct hill and rate for stage " .. (i+1), function()
        T.eq(udg_KOTH_Level, i+2, "aura rank")
        T.eq(udg_KOTH_Gold_Rewarded, ({9,12,18})[i], "gold")
        T.eq(udg_KOTH_HP, ({900,1300,1750})[i], "health")
        T.ok(T.saw(1, "The " .. ({"second","third","fourth"})[i] .. " hill has spawned at a rate of "
            .. udg_KOTH_Gold_Rewarded .. "g") > 0, "announcement")
    end)
end
udg_mode_overdrive = true
Trig_KOTH_Fourth_Hill_Actions()
T.check("fourth hill uses its Overdrive values", function()
    T.eq(udg_KOTH_Gold_Rewarded, 30, "gold")
    T.ok(T.saw(1, "fourth hill has spawned at a rate of 30g") > 0, "announcement")
end)
