T.lobby()
T.boot()
T.check("only an explicitly switched base uses the five alternate production slots", function()
    -- Initialize as the production scheduler does. This does not enable any gold rule.
    local base = T.unit(1, "h002")
    udg_base[1] = base
    AXState = InitHashtable()
    for _, pair in ipairs({{17,51},{44,51},{4,52},{32,52},{1,53},{34,53},{16,54},{50,54},{10,55},{40,55}}) do
        SaveBoolean(AXState,GetHandleId(base),GetUnitTypeId(base),false)
        T.eq(AXSlot(pair[1],1),pair[1],"unchanged normal slot")
        SaveBoolean(AXState,GetHandleId(base),GetUnitTypeId(base),true)
        T.eq(AXSlot(pair[1],1),pair[2],"alternate slot")
    end
    T.eq(AXSlot(0,1),0,"the Footman slot does not switch")
end)
T.check("Public XP catch-up follows the level and Colossal boundaries", function()
    local h = T.unit(1,"Hpal")
    P67_Reached4,P67_Reached6,P67_FirstColo,FF_XP13,FF_XP16=false,false,false,false,false
    SetHeroLevel(h,5,false)
    T.eq(P67_HeroRate(h),150,"level five before first wave")
    P67_FirstColo=true
    SetHeroLevel(h,6,false)
    T.eq(P67_HeroRate(h),200,"below seven after wave one")
    SetHeroLevel(h,7,false)
    T.eq(P67_HeroRate(h),100,"at level seven")
    FF_XP13=true
    SetHeroLevel(h,9,false)
    T.eq(P67_HeroRate(h),200,"below ten after a hero reaches thirteen")
    SetHeroLevel(h,10,false)
    T.eq(P67_HeroRate(h),100,"catch-up ends at ten")
    FF_XP16=true
    T.eq(P67_HeroRate(h),200,"next milestone catches level ten")
    udg_maphack[1]=true
    T.eq(P67_HeroRate(h),25,"penalty has precedence")
end)
