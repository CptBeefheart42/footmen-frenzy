function AXFood takes nothing returns nothing
    local integer i=1
    local integer n
    local player p
    loop
        exitwhen i>12
        if udg_player_active[i] then
            set p=Player(i-1)
            set n=AXCount(i)
            call MGSync(i,p)
            call SetPlayerState(p,PLAYER_STATE_FOOD_CAP_CEILING,60)
            call SetPlayerState(p,PLAYER_STATE_RESOURCE_FOOD_CAP,60)
            call SetPlayerState(p,PLAYER_STATE_RESOURCE_FOOD_USED,n)
        endif
        set i=i+1
    endloop
    set p=null
endfunction
