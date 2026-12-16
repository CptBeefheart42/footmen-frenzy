-- The RC6 bounty timer, ordinary Public after mass, and the separate Team Gold capture path.
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

T.check("same-team hill death preserves ownership and the hold counter", function()
    local team=udg_teamnumber[1]
    local killer=T.unit(1,T.footman())
    local caps, a,b=DPS_Caps[1],T.gold(1),T.gold(2)
    local total=udg_KOTH_Team_Gold_Earned_Total[team]
    GetKillingUnitBJ=function() return killer end
    local resets=0
    TriggerExecute=function(t) if t==gg_trg_KOTH_Reset_Hill then resets=resets+1 end end
    StartTimerBJ=function() error("income timer restarted") end
    udg_KOTH_Player=Player(1)
    udg_KOTH_Team_Number=team
    udg_KOTH_Gold_Bounty=20
    udg_KOTH_Team_Gold_Earned_Reset[team]=297
    Trig_KOTH_Hill_Dies_Actions()
    T.eq(resets,1,"hill recreated")
    T.eq(udg_KOTH_Player,Player(1),"owner")
    T.eq(DPS_Caps[1]-caps,0,"capture counter")
    T.eq(T.gold(1)-a,0,"capturer")
    T.eq(T.gold(2)-b,0,"ally")
    T.eq(udg_KOTH_Team_Gold_Earned_Total[team]-total,0,"actual team payout")
    T.eq(udg_KOTH_Team_Gold_Earned_Reset[team],297,"income counter")
end)
