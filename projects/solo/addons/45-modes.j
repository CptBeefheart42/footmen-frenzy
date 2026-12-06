// FF addons (Solo map only) — keep the retired mode's result key for existing parsers.

function FF_MM_Extra takes nothing returns nothing
    set FF_us_modeExtra = ",nopool=0"
endfunction

function FF_MM_Init takes nothing returns nothing
    set FF_us_modeHook = CreateTrigger()
    call TriggerAddAction(FF_us_modeHook, function FF_MM_Extra)
endfunction
