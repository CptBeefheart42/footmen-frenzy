function Trig_Helios_Collision_Configuration_Actions takes nothing returns nothing
    // --------
    // Condition Configuration
    // Unit is a ground unit
    set udg_HC_ConditionConfig[0]=true
    // Unit is a structure
    set udg_HC_ConditionConfig[1]=false
    // Unit is magic immune
    set udg_HC_ConditionConfig[2]=false
    // Unit belongs to an enemy player
    set udg_HC_ConditionConfig[3]=true
    // Unit is alive
    set udg_HC_ConditionConfig[4]=true
    // Determines the area that will be effected by Magnetism
    set udg_HC_ExplosionAOE=500.00
    set udg_HC_AoeBase=400.00
    set udg_HC_AoePerLevel=75.00
    // Determines the strength of the magnetism
    set udg_HC_MagnetismStrengthBase=575.00
    set udg_HC_MagnetismStrengthPerLevel=75.00
    set udg_HC_MagnetismDistanceMultiplyer=1.00
    set udg_HC_MagnetismCap=20.00
    // Determines the damage done by the blast
    set udg_HC_ExplosionDamageBase=300.00
    set udg_HC_ExplosionDamagePerLevel=150.00
    // Determines the strength of the blast
    set udg_HC_BlastDistanceBase=5.00
    set udg_HC_BlastDistanceMultiplyer=0.01
    set udg_HC_HeightMultiplyer=0.20
    set udg_HC_BlastSpeed=16.00
    set udg_HC_BlastCap=550.00
    // Determines the speed of the Sun travelling
    set udg_HC_SunSpeed=9.50
    // Determines the amount of Orbs surround the Sun
    set udg_HC_OrbCountBase=3
    set udg_HC_OrbCountPerLevel=0
    // Determines the amount of Wind that surrounds the Sun
    set udg_HC_WindCountBase=5
    set udg_HC_WindCountPerLevel=2
    // Determines how fast the Orbs Spin around
    set udg_HC_FireOrbSpinSpeed=9.00
    // Determines how fast the Wind Spins around
    set udg_HC_WindSpinSpeed=7.00
    // Determines how far the orbs are from the sun
    set udg_HC_OrbDistance=150.00
    // Determines how far the wind is from the sun
    set udg_HC_WindDistance=150.00
    // Determines how long the dummies will remain after their usefulness has ended
    set udg_HC_DummyExpirationTimers=2.00
    // Determines the scaling of the Sun and its SFX
    set udg_HC_EffectScalingOrbs=90.00
    set udg_HC_EffectScalingWind=90.00
    set udg_HC_EffectScalingSun=80.00
    set udg_HC_EffectScalingBlast=120.00
    // Determines the Height given to the sun and its effects
    set udg_HC_EffectZOrbs=100.00
    set udg_HC_EffectZSun=0.00
    set udg_HC_EffectZWind=0.00
    set udg_HC_EffectZBlast=0.00
    // Determines the unit model used as the Sun
    set udg_HC_SunSFX="war3mapImported\\SuperLightningBall.mdx"
    // Determines the model used for the revolving fire orbs
    set udg_HC_FireOrbSFX="Abilities\\Weapons\\PhoenixMissile\\Phoenix_Missile.mdl"
    // Determines the unit model used for the burning of the targets
    set udg_HC_BurnSFX="war3mapImported\\Void Rain Missile.mdx"
    // Determines the unit model used as the rotatingwind
    set udg_HC_WindSFX="Abilities\\Spells\\Other\\Tornado\\Tornado_Target.mdl"
    // Determines the SFX used upon explosion
    set udg_HC_ExplosionSFX="war3mapImported\\EMPBomb.mdx"
    // Determines the spell used to act as the activation spell
    set udg_HC_Spell='A0OA'
    // Determines the Dummy used to attach all the effects to
    set udg_HC_DummyType='u015'
endfunction
