function Trig_Update_base_variable_Func004C takes nothing returns boolean
    if ( not ( GetPlayerTechCountSimple('R009', ConvertedPlayer(udg_temp_playernumber)) == 1 ) ) then
        return false
    endif
    return true
endfunction
