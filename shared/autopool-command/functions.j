function Trig_autopool_command_Func004Func005C takes nothing returns boolean
    if ( not ( udg_player_active[GetConvertedPlayerId(udg_ally1[udg_temp_playernumber])] == true ) ) then
        return false
    endif
    return true
endfunction

function Trig_autopool_command_Func004Func006C takes nothing returns boolean
    if ( not ( udg_player_active[GetConvertedPlayerId(udg_ally2[udg_temp_playernumber])] == true ) ) then
        return false
    endif
    return true
endfunction
