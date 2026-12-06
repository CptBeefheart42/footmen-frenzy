function AkamaDrainClear takes unit caster returns nothing
    local integer i = GetUnitUserData(caster)
    if AkamaDrainWatch[i] != null then
        call DestroyTrigger(AkamaDrainWatch[i])
        set AkamaDrainWatch[i] = null
        set AkamaDrainHero[i] = null
        set AkamaDrainTick[i] = false
    endif
endfunction
