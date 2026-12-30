function Trig_autopool_time_Func001Func001C takes nothing returns boolean
    if ( not ( udg_player_active[udg_autopoolto[udg_temp_playernumber]] == true ) ) then
        return false
    endif
    if ( not ( udg_autopoolto[udg_temp_playernumber] >= 1 ) ) then
        return false
    endif
    if ( not ( GetPlayerState(ConvertedPlayer(udg_temp_playernumber), PLAYER_STATE_RESOURCE_GOLD) > udg_pool_threshold[udg_temp_playernumber] ) ) then
        return false
    endif
    return true
endfunction
