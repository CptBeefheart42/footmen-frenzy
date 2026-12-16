-- Run both maps' real capture and income triggers. Accelerate the tier events only.
T.lobby()
T.boot()
if T.map == "799x" then
    T.advance(2)
    require("modes").startPro()
    T.advance(10)
else
    T.advance(40)
end
T.pickHeroes()
T.advance(2)
if not udg_KOTH_Hill then Trig_KOTH_Setup_Actions() end
local team = udg_teamnumber[1]
local killer = T.unit(1, T.footman())
for i, change in ipairs({Trig_KOTH_Second_Hill_Actions, Trig_KOTH_Third_Hill_Actions,
                         Trig_KOTH_Fourth_Hill_Actions}) do
    T.kill(udg_KOTH_Hill, killer)
    local before = udg_KOTH_Team_Gold_Earned_Total[team]
    T.advance(3.1)
    local paid = udg_KOTH_Team_Gold_Earned_Total[team]
    change()
    local reserve = udg_KOTH_Gold_Remaining
    T.advance(6.1)
    T.check("tier " .. (i+1) .. " stops income until a new capture", function()
        T.ok(paid > before, "the previous capture started income")
        T.eq(udg_KOTH_Player, Player(PLAYER_NEUTRAL_PASSIVE), "neutral")
        T.eq(TimerGetRemaining(udg_KOTH_Income_Timer), 0, "paused income")
        T.eq(udg_KOTH_Team_Number, 0, "no stale team")
        T.eq(udg_KOTH_Team_Gold_Earned_Reset[team], 0, "new hold")
        T.eq(udg_KOTH_Team_Gold_Earned_Total[team], paid, "no credit while neutral")
        T.eq(udg_KOTH_Gold_Remaining, reserve, "no income spent")
    end)
end
