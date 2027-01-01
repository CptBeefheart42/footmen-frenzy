// FF addon, main (9v3) map only (FF_JASS_MAP_ADDONS): the minimap picture of observers.
//
// The game spreads the minimap's terrain picture over the watcher's camera limits plus 512 on every side and places
// the building dots in that same area. The map's own picture (war3mapMap.blp) fits the players' limits. An observer's
// camera reaches the whole playable area (30-observercamera.j), so an observer gets a picture of that larger area:
// ObserverMinimap.blp, drawn by tools/observer_minimap.py.

globals
    constant string FF_OM_PICTURE = "war3mapImported\\ObserverMinimap.blp"
endglobals

// The picture changes on the observer's own screen only, like the camera limits (no desync).
function FF_OM_ShowPicture takes nothing returns nothing
    call DestroyTimer(GetExpiredTimer())
    if FF_oc_CanObserve(GetLocalPlayer()) then
        call BlzChangeMinimapTerrainTex(FF_OM_PICTURE)
    endif
endfunction

// Called from FF_MapInit (90-start.j): the picture comes with the observers' camera limits (30-observercamera.j).
function FF_OM_Init takes nothing returns nothing
    call TimerStart(CreateTimer(), 1.5, false, function FF_OM_ShowPicture)
endfunction
