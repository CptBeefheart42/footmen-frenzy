function AXSwitch takes nothing returns nothing
    local integer id=GetSpellAbilityId()
    local unit b=GetTriggerUnit()
    local integer key=GetHandleId(b)
    local integer typ=GetUnitTypeId(b)
    local string msg
    local boolean alt=not LoadBoolean(AXState,key,typ)
    local timer lock
    if id!='AXT0' and id!='AXT1' and id!='AXT2' and id!='AXT3' and id!='AXT4' then
        set b=null
        return
    endif
    if HaveSavedHandle(AXState,key,-60) then
        set b=null
        return
    endif
    if id=='AXT0' then
        set BACountdown[GetPlayerId(GetOwningPlayer(b))+1]=0
        set msg="Ghoul"
        if alt then
            set msg="Burning Archer"
        endif
    elseif id=='AXT1' then
        set msg="Dryad"
        set MGCountdown[GetPlayerId(GetOwningPlayer(b))+1]=0
        if alt then
            set msg="Mountain Giant"
        endif
    elseif id=='AXT2' then
        set msg="Knight"
        if alt then
            set msg="Marine"
        endif
    elseif id=='AXT3' then
        set GruntCountdown[GetPlayerId(GetOwningPlayer(b))+1]=0
        set msg="Berserker"
        if alt then
            set msg="Grunt"
        endif
    elseif id=='AXT4' then
        set msg="Warlock"
        if alt then
            set msg="Kodo Beast"
        endif
    else
        set b=null
        return
    endif
    call SaveBoolean(AXState,key,typ,alt)
    set lock=CreateTimer()
    call SaveTimerHandle(AXState,key,-60,lock)
    call SaveUnitHandle(AXState,GetHandleId(lock),0,b)
    call TimerStart(lock,60.,false,function AXUnlockProduction)
    set lock=null
    call DisplayTimedTextToPlayer(GetOwningPlayer(b),0,0,5,"Now producing: "+msg)
    set b=null
endfunction
