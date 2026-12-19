function SF_PageSelectFilter takes nothing returns boolean
    return ( GetUnitTypeId(GetFilterUnit()) == sf_page_target_type )
endfunction

function SF_PageSelectEnum takes nothing returns nothing
    call SelectUnitForPlayerSingle(GetEnumUnit(), udg_temp_player)
endfunction

function SF_PageTargetForSelector takes integer selector returns integer
    if ( selector == 'h02U' ) then
        return 'n02U'
    endif
    if ( selector == 'h02V' ) then
        return 'n00R'
    endif
    if ( selector == 'h03P' ) then
        return 'n03L'
    endif
    if ( selector == 'h03O' ) then
        return 'n02U'
    endif
    if ( selector == 'h02X' ) then
        return 'n02V'
    endif
    if ( selector == 'h03S' ) then
        return 'n03Z'
    endif
    if ( selector == 'h02Y' ) then
        return 'n02N'
    endif
    if ( selector == 'h03T' ) then
        return 'n02V'
    endif
    if ( selector == 'h037' ) then
        return 'n02Z'
    endif
    if ( selector == 'h038' ) then
        return 'n01Y'
    endif
    return 0
endfunction

function Trig_page_system_Actions takes nothing returns nothing
    local integer target
    local real x
    local real y
    local group g
    local boolexpr filt
    set udg_temp_unit=GetSoldUnit()
    set udg_temp_player=GetOwningPlayer(udg_temp_unit)
    set target=SF_PageTargetForSelector(GetUnitTypeId(udg_temp_unit))
    // Unrelated sold unit: no selection clear, no removal, no enumeration.
    if ( target == 0 ) then
        return
    endif
    // Coordinate-based enumeration reproduces GetUnitLoc + 512-radius
    // GetUnitsInRangeOfLocMatching exactly, without the leaked unit location.
    set x=GetUnitX(udg_temp_unit)
    set y=GetUnitY(udg_temp_unit)
    call ClearSelectionForPlayer(udg_temp_player)
    call RemoveUnit(udg_temp_unit)
    set sf_page_target_type=target
    set g=CreateGroup()
    set filt=Condition(function SF_PageSelectFilter)
    call GroupEnumUnitsInRange(g, x, y, 512.00, filt)
    call ForGroup(g, function SF_PageSelectEnum)
    call DestroyGroup(g)
    call DestroyBoolExpr(filt)
    set g=null
    set filt=null
endfunction
