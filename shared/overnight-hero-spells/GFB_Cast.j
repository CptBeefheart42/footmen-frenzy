function GFB_Cast takes unit u returns nothing
    local integer k = GetHandleId(u)
    local integer n = LoadInteger(GFB_Data, k, 0)
    local timer t
    if n == 0 then
        set n = 4
        set t = CreateTimer()
        call SaveTimerHandle(GFB_Data, k, 1, t)
        call SaveUnitHandle(GFB_Data, GetHandleId(t), 0, u)
        call TimerStart(t, 4.0, false, function GFB_End)
    endif
    set n = n - 1
    call SaveInteger(GFB_Data, k, 0, n)
    if n == 0 then
        set t = LoadTimerHandle(GFB_Data, k, 1)
        call FlushChildHashtable(GFB_Data, GetHandleId(t))
        call PauseTimer(t)
        call DestroyTimer(t)
        call FlushChildHashtable(GFB_Data, k)
    endif
    set t = CreateTimer()
    call SaveUnitHandle(GFB_Data, GetHandleId(t), 0, u)
    call TimerStart(t, 0.0, false, function GFB_Ready)
    set t = null
endfunction
