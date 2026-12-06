function Trig_SovietSniper_Decoy_Bomb_Loop_Func002Func005Func003C takes nothing returns boolean
    if ( not ( ModuloInteger(udg_SovietSniper_DB_Duration[udg_SovietSniper_CV], 75) == 0 ) ) then
        return false
    endif
    return true
endfunction
