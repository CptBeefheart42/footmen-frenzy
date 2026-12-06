function Trig_Pounce_Loop_Func002Func025Func015Func008A takes nothing returns nothing
    set udg_HCr_Target[0]=GetEnumUnit()
    if ( Trig_Pounce_Loop_Func002Func025Func015Func008Func002C() ) then
        // DAMAGE
        if ( Trig_Pounce_Loop_Func002Func025Func015Func008Func002Func002C() ) then
            call UnitDamageTargetBJ(udg_HCr_Caster, udg_HCr_Target[0], udg_Pounce_Damage[udg_HCr_CV], ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
            call AddSpecialEffectTargetUnitBJ("origin", udg_HCr_Target[0], "Abilities\\Weapons\\GryphonRiderMissile\\GryphonRiderMissile.mdl")
            call DestroyEffectBJ(GetLastCreatedEffectBJ())
            //                                                                                                                    
            // APPLY KNOCK-UP EFFECT - (Note: Height is not perfect so use a higher value than normal):
            set udg_KnockUp_Target=udg_HCr_Target[0]
            set udg_KnockUp_Height=250.00
            set udg_KnockUp_Duration=1.00
            call TriggerExecute(gg_trg_KnockUp_Apply)
        else
            // HEAL
        endif
    else
    endif
endfunction
