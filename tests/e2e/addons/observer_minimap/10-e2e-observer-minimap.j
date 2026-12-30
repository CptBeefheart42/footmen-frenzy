// e2e scenario "observer_minimap" (799X): the terrain picture on an observer's minimap lies under the building dots.
// The client watches from slot 13. The minimap is enlarged for a sharp measurement and gets magenta marks at known
// places (`mark`): the game puts them where it puts buildings. The judge reads from a screenshot where the marks are,
// then finds the size at which the picture fits the map's real terrain best (`ground`: 1 = solid ground, 0 = black
// area, by the terrain's flying paths).

globals
    constant real FF_E2E_OM_LEFT = 0.15
    constant real FF_E2E_OM_BOTTOM = 0.06
    constant real FF_E2E_OM_SIZE = 0.44
    constant real FF_E2E_OM_MARK = 3000.0
    constant real FF_E2E_OM_STEP = 128.0
endglobals

// The minimap takes its new size with the next change of the camera limits: they are set to what they are.
function FF_E2E_OmBig takes nothing returns nothing
    local framehandle f = BlzGetOriginFrame(ORIGIN_FRAME_MINIMAP, 0)
    local real minx = GetCameraBoundMinX()
    local real miny = GetCameraBoundMinY()
    local real maxx = GetCameraBoundMaxX()
    local real maxy = GetCameraBoundMaxY()
    call BlzFrameClearAllPoints(f)
    call BlzFrameSetAbsPoint(f, FRAMEPOINT_BOTTOMLEFT, FF_E2E_OM_LEFT, FF_E2E_OM_BOTTOM)
    call BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPRIGHT, FF_E2E_OM_LEFT + FF_E2E_OM_SIZE, FF_E2E_OM_BOTTOM + FF_E2E_OM_SIZE)
    call SetCameraBounds(minx, miny, minx, maxy, maxx, maxy, maxx, miny)
    set f = null
endfunction

function FF_E2E_OmMark takes real x, real y returns nothing
    call CreateMinimapIcon(x, y, 255, 0, 255, "UI\\Minimap\\MiniMap-Hero.mdl", FOG_OF_WAR_VISIBLE)
    call FF_E2E_Row("mark,x=" + FF_E2E_R2S(x) + ",y=" + FF_E2E_R2S(y))
endfunction

// One row per line of the map from north to south, a digit every 128 from x = -3264 on.
function FF_E2E_OmGround takes nothing returns nothing
    local real y = 3008.0
    local real x
    local string row
    loop
        exitwhen y < -3520.0
        set x = -3264.0
        set row = ""
        loop
            exitwhen x > 3264.0
            set row = row + FF_E2E_Bool(not IsTerrainPathable(x, y, PATHING_TYPE_FLYABILITY))
            set x = x + FF_E2E_OM_STEP
        endloop
        call FF_E2E_Row("ground,y=" + FF_E2E_R2S(y) + ",x0=-3264,step=" + FF_E2E_R2S(FF_E2E_OM_STEP) + ",row=" + row)
        set y = y - FF_E2E_OM_STEP
    endloop
endfunction

function FF_E2E_OmDone takes nothing returns nothing
    call FF_E2E_Done()
endfunction

function FF_E2E_OmShot takes nothing returns nothing
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq shot")
    call FF_E2E_After(8.0, function FF_E2E_OmDone)
endfunction

function FF_E2E_OmStart takes nothing returns nothing
    call FF_E2E_Row("limits,minx=" + FF_E2E_R2S(GetCameraBoundMinX()) + ",miny=" + FF_E2E_R2S(GetCameraBoundMinY()) + ",maxx=" + FF_E2E_R2S(GetCameraBoundMaxX()) + ",maxy=" + FF_E2E_R2S(GetCameraBoundMaxY()))
    call FF_E2E_OmBig()
    call FF_E2E_OmMark(-FF_E2E_OM_MARK, -FF_E2E_OM_MARK)
    call FF_E2E_OmMark(FF_E2E_OM_MARK, -FF_E2E_OM_MARK)
    call FF_E2E_OmMark(-FF_E2E_OM_MARK, FF_E2E_OM_MARK - 500.0)
    call FF_E2E_OmMark(FF_E2E_OM_MARK, FF_E2E_OM_MARK - 500.0)
    call FF_E2E_OmGround()
    call FF_E2E_After(2.0, function FF_E2E_OmShot)
endfunction

function FF_E2E_HostClick takes nothing returns string
    return ""
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_Begin("observer_minimap")
    call FF_E2E_After(2.0, function FF_E2E_OmStart)
endfunction
