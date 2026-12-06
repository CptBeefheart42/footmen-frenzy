function Trig_HERO_Myrmidon_Sinkhole_suck_Func001Func001Func007A takes nothing returns nothing
    local unit suckedUnit= GetEnumUnit()
    local real unitX= GetUnitX(suckedUnit)
    local real unitY= GetUnitY(suckedUnit)
    set udg_temp_degree=bj_RADTODEG * Atan2(GetLocationY(udg_waterfall_mid[udg_X]) - unitY, GetLocationX(udg_waterfall_mid[udg_X]) - unitX)
    call SetUnitPosition(suckedUnit, unitX + 1.00 * Cos(udg_temp_degree * bj_DEGTORAD), unitY + 1.00 * Sin(udg_temp_degree * bj_DEGTORAD))
    set suckedUnit=null
endfunction
