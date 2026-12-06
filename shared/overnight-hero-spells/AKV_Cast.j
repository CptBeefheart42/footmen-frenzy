function AKV_Cast takes nothing returns nothing
    local unit h=GetTriggerUnit()
    local integer id=GetSpellAbilityId()
    local timer t
    local integer key
    local integer rank
    local unit source
    local integer i=0
    local effect fx
    if GetUnitTypeId(h)=='E00Z' and not IsUnitIllusion(h) then
        if id=='ASHS' or id=='ABLI' then
            set t=CreateTimer()
            call SaveUnitHandle(AKV_Data,GetHandleId(t),2,h)
            call TimerStart(t,0.,false,function AKV_Landed)
        elseif id=='AkSv' then
            set rank=GetUnitAbilityLevel(h,id)
            set t=CreateTimer()
            set key=GetHandleId(t)
            set source=CreateUnit(GetOwningPlayer(h),'h01K',GetUnitX(h),GetUnitY(h),0.)
            call UnitAddAbility(source,'AkSi')
            call SetUnitAbilityLevel(source,'AkSi',rank)
            call SaveUnitHandle(AKV_Data,key,0,h)
            call SaveUnitHandle(AKV_Data,key,1,source)
            call SaveReal(AKV_Data,key,4,0.78*(400.+100.*rank))
            loop
                exitwhen i==4
                set fx=AddSpecialEffect("Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl",GetUnitX(h),GetUnitY(h))
                call BlzSetSpecialEffectColor(fx,40,35,48)
                call BlzSetSpecialEffectAlpha(fx,25)
                call BlzSetSpecialEffectScale(fx,0.6)
                call SaveEffectHandle(AKV_Data,key,10+i,fx)
                set i=i+1
            endloop
            call AKV_Pulse(key,h,source,0)
            call TimerStart(t,0.20,true,function AKV_Tick)
        endif
    endif
    set fx=null
    set source=null
    set t=null
    set h=null
endfunction
