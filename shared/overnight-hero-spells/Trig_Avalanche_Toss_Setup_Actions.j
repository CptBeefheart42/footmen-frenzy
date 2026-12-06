function Trig_Avalanche_Toss_Setup_Actions takes nothing returns nothing
    // Define the interval for Toss (shorter = more precise and smoother animation but less efficient):
    set udg_Avalanche_TS_Interval=0.02
    call TriggerRegisterTimerEventPeriodic(gg_trg_Avalanche_Toss_Loop, udg_Avalanche_TS_Interval)
    //                                                                                                                    
    // Define the amount of damage Toss deals to nearby enemy units [Put the level in the brackets]:
    set udg_Avalanche_TS_Damage[1]=90.00
    set udg_Avalanche_TS_Damage[2]=140.00
    set udg_Avalanche_TS_Damage[3]=200.00
    set udg_Avalanche_TS_Damage[4]=250.00
    set udg_Avalanche_TS_Damage[5]=330.00
    set udg_Avalanche_TS_Damage[6]=500.00
endfunction
