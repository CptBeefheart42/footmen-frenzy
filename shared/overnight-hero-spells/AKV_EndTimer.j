function AKV_EndTimer takes timer t returns nothing
    call FlushChildHashtable(AKV_Data, GetHandleId(t))
    call PauseTimer(t)
    call DestroyTimer(t)
endfunction
