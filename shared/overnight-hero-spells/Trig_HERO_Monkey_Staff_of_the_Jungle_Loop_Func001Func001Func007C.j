function Trig_HERO_Monkey_Staff_of_the_Jungle_Loop_Func001Func001Func007C takes nothing returns boolean
    if ( not ( DistanceBetweenPoints(udg_StaffJungle_start_location[udg_X], udg_StaffJungle_location[udg_X]) >= 900.00 ) ) then
        return false
    endif
    return true
endfunction
