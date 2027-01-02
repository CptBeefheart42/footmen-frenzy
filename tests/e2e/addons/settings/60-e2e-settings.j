// e2e scenario "settings" (799X): the Settings window, the top bar and the players' own files on the real client, with
// real clicks and keys. The map is started three times on the same computer (starts.json):
//   new       a player whose ff-config.txt holds a zoom and hero keys: opens every page, changes every option, uses the keys
//   again     the same player; the runner broke one value in the saved file and added an option of a later version
//   observer  a bot's client at an observer's place, with a saved file
//
// A stage is a list of steps for the runner, which ends by typing "done <n>" into the chat; then the next one starts.
// What happens is recorded as it happens, ten times a second, after the stage's own row (`stage,name=..`):
//   page,label=..      the window shows this page; label=- once it is closed
//   option,<name>=..   an option of the player has a new value
//   quests,open=1      the game's quest log came up (it never should)
//   skin,wears=..      the veil the client's heroes wear for everybody, the one of the hero H005 (hero=..), how many heroes
//                      have their own skins (own=..) and the skin of the shop that is tried on (tries=..)
//   table,skip=..      how many rows of the table of heroes are above the shown ones
//   spell / item       the client's hero cast a skill / used an item
//   aimed,at=..        and hit the enemy (enemy) or the own base (home)
//   kept,hero=..       what is selected after choosing keys, and after aiming items
//
// With the page "Hotkeys" switched off (`scope,hotkeys=0`) the keys of the saved file must do nothing, and F2 and F3 their
// standard jobs; with it (settings.json: "menu", "pages", "hotkeys") the player gives every key a new one and uses it.

globals
    string array FF_E2E_seRow
    integer FF_E2E_seRows = 0
    string FF_E2E_sePage = "-"
    string array FF_E2E_seSeen
    boolean FF_E2E_seQuests = false
    string FF_E2E_seSkin = "skin,wears=0,hero=0,own=0,tries=0"
    // when the enemies' bases fell, in game seconds
    integer FF_E2E_seFell = 0
    integer FF_E2E_seSkip = 0
    unit FF_E2E_seHero = null
    unit FF_E2E_seFriend = null
    unit FF_E2E_seEnemy = null
    unit FF_E2E_seTroop = null
    integer FF_E2E_seCase = 0
    boolean FF_E2E_sePoolOpen = false
    // where the camera looks: the targets stand here, the heroes a little to the left
    real FF_E2E_seX = 0.0
    real FF_E2E_seY = 0.0
endglobals

// --- steps for the runner --------------------------------------------------------------------------------------

// Adds a step. A row of the phase file holds 259 characters, so long stages take several rows.
function FF_E2E_SeStep takes string step returns nothing
    local string row = FF_E2E_seRow[FF_E2E_seRows]
    if row == null or row == "" then
        set FF_E2E_seRow[FF_E2E_seRows] = step
    elseif StringLength(row) + StringLength(step) > 230 then
        set FF_E2E_seRows = FF_E2E_seRows + 1
        set FF_E2E_seRow[FF_E2E_seRows] = step
    else
        set FF_E2E_seRow[FF_E2E_seRows] = row + "; " + step
    endif
endfunction

// A point of the Settings window (its own pixels) as the runner wants it: fractions of the game's 4:3 area. The
// window's frame takes 31 of the client's 824 pixels at the top and a little at each side.
function FF_E2E_SeAt takes integer x, integer y returns string
    local real fx = (FF_UI_LEFT + x) * FF_UI_PX / 0.8
    local real fy = (FF_UI_TOP + y) * FF_UI_PX / 0.6
    return R2SW(0.02246 + fx * 0.9551, 1, 4) + " " + R2SW((31.0 + fy * 787.0) / 824.0, 1, 4)
endfunction

function FF_E2E_SeTap takes integer x, integer y returns nothing
    call FF_E2E_SeStep("tap " + FF_E2E_SeAt(x, y))
endfunction

// A click at x, y of the open page.
function FF_E2E_SeTapPage takes integer x, integer y returns nothing
    call FF_E2E_SeTap(FF_UI_PAGE_LEFT + x, FF_UI_PAGE_TOP + y)
endfunction

function FF_E2E_SeKey takes string key returns nothing
    call FF_E2E_SeStep("key " + key)
endfunction

function FF_E2E_SeTapSettings takes nothing returns nothing
    call FF_E2E_SeStep("tap 0.0758 0.0546")
endfunction

function FF_E2E_SeTapSkins takes nothing returns nothing
    call FF_E2E_SeStep("tap 0.825 0.0546")
endfunction

// A click on the target: the chest of the hero standing where the camera looks.
function FF_E2E_SeTapTarget takes nothing returns nothing
    call FF_E2E_SeStep("tap 0.5 0.412")
endfunction

// A click on a page's button in the list at the left.
function FF_E2E_SeTapNav takes string label returns nothing
    local integer y = 140
    if label == "End screen" then
        set y = 182
    elseif label == "Hotkeys" then
        set y = 224
    elseif label == "Library" then
        set y = 292
    elseif label == "Commands" then
        set y = 334
    elseif label == "What's new" then
        set y = 376
    elseif label == "Credits" then
        set y = 418
    elseif label == "General" then
        set y = 114
    elseif label == "Custom heroes" then
        set y = 156
    elseif label == "How it works" then
        set y = 546
    endif
    call FF_E2E_SeTap(142, y)
endfunction

// Opens the drop-down at y of the open page and takes its entry `entry` (0 first).
function FF_E2E_SePick takes integer y, integer entry returns nothing
    call FF_E2E_SeTapPage(629, y + 19)
    call FF_E2E_SeTapPage(629, y + 61 + 34 * entry)
endfunction

// Clicks the key button at x, y of the page "Hotkeys" and presses the new key.
function FF_E2E_SeGive takes integer x, integer y, string key returns nothing
    call FF_E2E_SeTapPage(x, y)
    call FF_E2E_SeKey(key)
endfunction

// Hands the steps to the runner; `next` runs once it typed the last one.
function FF_E2E_SePlay takes string stage, code next returns nothing
    local integer i = 0
    call FF_E2E_Row("stage,name=" + stage + ",t=" + I2S(FF_E2E_Now()))
    set FF_E2E_waitText = "done " + I2S(FF_E2E_phase + FF_E2E_seRows + 1)
    set FF_E2E_next = next
    call FF_E2E_SeStep("chat " + FF_E2E_waitText)
    call PreloadGenClear()
    call PreloadGenStart()
    loop
        exitwhen i > FF_E2E_seRows
        set FF_E2E_phase = FF_E2E_phase + 1
        call Preload("WAIT " + I2S(FF_E2E_phase) + " seq " + FF_E2E_seRow[i])
        set FF_E2E_seRow[i] = ""
        set i = i + 1
    endloop
    call PreloadGenEnd("ff_e2e_phase.txt")
    set FF_E2E_seRows = 0
endfunction

// --- what happens ----------------------------------------------------------------------------------------------

function FF_E2E_SeWatchSkin takes nothing returns nothing
    local string row = "skin,wears=" + I2S(FF_SK_Worn(1, 0, FF_SK_VEILS)) + ",hero=" + I2S(FF_SK_Worn(1, FF_SK_HeroOf('H005'), FF_SK_VEILS)) + ",own=" + I2S(FF_SK_ownSets[1]) + ",tries=" + I2S(FF_SK_trying[1])
    if row != FF_E2E_seSkin then
        set FF_E2E_seSkin = row
        call FF_E2E_Row(row)
    endif
    if FF_HT_skip != FF_E2E_seSkip then
        set FF_E2E_seSkip = FF_HT_skip
        call FF_E2E_Row("table,skip=" + I2S(FF_HT_skip))
    endif
endfunction

function FF_E2E_SeWatch takes nothing returns nothing
    local framehandle quests = BlzGetFrameByName("QuestDialog", 0)
    local string page = "-"
    local integer i = 1
    if FF_UI_shown > 0 then
        set page = FF_UI_pageLabel[FF_UI_page[FF_UI_shown]]
    endif
    if page != FF_E2E_sePage then
        set FF_E2E_sePage = page
        call FF_E2E_Row("page,label=" + page)
    endif
    loop
        exitwhen i > FF_SO_count
        if FF_SO_mine[i] != FF_E2E_seSeen[i] then
            set FF_E2E_seSeen[i] = FF_SO_mine[i]
            call FF_E2E_Row("option," + FF_SO_name[i] + "=" + FF_SO_mine[i])
        endif
        set i = i + 1
    endloop
    call FF_E2E_SeWatchSkin()
    if quests != null and BlzFrameIsVisible(quests) and not FF_E2E_seQuests then
        set FF_E2E_seQuests = true
        call FF_E2E_Row("quests,open=1")
    endif
    set quests = null
endfunction

function FF_E2E_SeOnSpell takes nothing returns nothing
    if GetTriggerUnit() == FF_E2E_seHero then
        call FF_E2E_Row("spell,id=" + FF_us_Id2S(GetSpellAbilityId()))
        if GetSpellTargetUnit() == FF_E2E_seEnemy then
            call FF_E2E_Row("aimed,at=enemy")
        elseif GetSpellTargetUnit() == udg_base[1] then
            call FF_E2E_Row("aimed,at=home")
        endif
    endif
endfunction

function FF_E2E_SeOnItem takes nothing returns nothing
    if GetTriggerUnit() == FF_E2E_seHero then
        call FF_E2E_Row("item,id=" + FF_us_Id2S(GetItemTypeId(GetManipulatedItem())))
    endif
endfunction

// The zoom as the map, the camera and both sliders have it.
function FF_E2E_SeZoom takes nothing returns nothing
    call FF_E2E_Row("zoom,is=" + I2S(zoom_Get()) + ",camera=" + FF_E2E_R2S(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE) + 0.5) + ",beside=" + FF_E2E_R2S(BlzFrameGetValue(zoom__slider) + 0.5) + ",page=" + FF_E2E_R2S(BlzFrameGetValue(FF_GP_zoom) + 0.5))
endfunction

// Every option that is not at its standard value, as the game has it for slot `slot`.
function FF_E2E_SeShared takes integer slot returns nothing
    local integer i = 1
    loop
        exitwhen i > FF_SO_count
        if FF_SO_shared[i] and FF_SO_Of(slot, i) != FF_SO_standard[i] then
            call FF_E2E_Row("shared," + FF_SO_name[i] + "=" + FF_SO_Of(slot, i))
        endif
        set i = i + 1
    endloop
endfunction

// What has been counted (51n-settings-usage.j).
function FF_E2E_SeUsage takes nothing returns nothing
    local integer i = 1
    loop
        exitwhen i > FF_SU_count
        if FF_SU_total[i] > 0 then
            call FF_E2E_Row("used,name=" + FF_SU_name[i] + ",n=" + I2S(FF_SU_total[i]))
        endif
        set i = i + 1
    endloop
endfunction

// --- the hero and the targets ----------------------------------------------------------------------------------

function FF_E2E_SeDummy takes integer slot returns unit
    local unit u = CreateUnit(Player(slot - 1), 'H005', FF_E2E_seX, FF_E2E_seY + 3000.0, 270.0)
    call BlzSetUnitMaxHP(u, 50000)
    call SetUnitState(u, UNIT_STATE_LIFE, 30000.0)
    call PauseUnit(u, true)
    call ShowUnit(u, false)
    return u
endfunction

// Puts a target where the camera looks, and the other one out of the way.
function FF_E2E_SeTarget takes unit here, unit away returns nothing
    call ShowUnit(away, false)
    call ShowUnit(here, true)
    call SetUnitPosition(here, FF_E2E_seX, FF_E2E_seY)
endfunction

// Gives the client a new hero of type `id` with skill `skill`, selected, its camera on the target and as close as the
// game's own: the player's zoom is another test.
function FF_E2E_SeNewHero takes integer id, integer skill returns nothing
    if FF_E2E_seHero != null then
        call RemoveUnit(FF_E2E_seHero)
    endif
    set FF_E2E_seHero = CreateUnit(Player(0), id, FF_E2E_seX - 300.0, FF_E2E_seY, 0.0)
    call SetHeroLevel(FF_E2E_seHero, 10, false)
    call SelectHeroSkill(FF_E2E_seHero, skill)
    call SetUnitState(FF_E2E_seHero, UNIT_STATE_MANA, GetUnitState(FF_E2E_seHero, UNIT_STATE_MAX_MANA))
    set udg_herO[1] = FF_E2E_seHero
    call ClearSelection()
    call SelectUnit(FF_E2E_seHero, true)
    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 1650.0, 0.0)
    call SetCameraPosition(FF_E2E_seX, FF_E2E_seY)
endfunction

// The first records, the events to watch and the targets.
function FF_E2E_SeSetUp takes nothing returns nothing
    local trigger t = CreateTrigger()
    call FF_E2E_Begin("settings")
    call FF_E2E_Row("scope,hotkeys=" + FF_E2E_Bool(FF_CFG_MENU_PAGES_HOTKEYS) + ",news=" + I2S(FF_NEWS_LISTS))
    call TriggerRegisterPlayerUnitEvent(t, Player(0), EVENT_PLAYER_UNIT_SPELL_EFFECT, null)
    call TriggerAddAction(t, function FF_E2E_SeOnSpell)
    set t = CreateTrigger()
    call TriggerRegisterPlayerUnitEvent(t, Player(0), EVENT_PLAYER_UNIT_USE_ITEM, null)
    call TriggerAddAction(t, function FF_E2E_SeOnItem)
    // the client's player is one of the map team here, so that the shop has something for them
    call FF_SK_Give(1, "map_team")
    // the values the game starts with belong to no stage
    call FF_E2E_SeWatch()
    call TimerStart(CreateTimer(), 0.10, true, function FF_E2E_SeWatch)
    set FF_E2E_seX = GetUnitX(udg_base[1]) + 400.0
    set FF_E2E_seY = GetUnitY(udg_base[1]) - 400.0
    set FF_E2E_seFriend = FF_E2E_SeDummy(2)
    set FF_E2E_seEnemy = FF_E2E_SeDummy(4)
    set t = null
endfunction

// --- start "observer" ------------------------------------------------------------------------------------------

// The automatic camera: 2 runs, 0 does not.
function FF_E2E_SeCamera takes nothing returns nothing
    call FF_E2E_Row("camera,mode=" + I2S(FF_oc_mode[GetPlayerId(GetLocalPlayer())]))
endfunction

// The match still runs on the client. The last of these records says when it was out: the map writes nothing after that.
function FF_E2E_SePlaying takes nothing returns nothing
    call FF_E2E_Row("playing,after=" + I2S(FF_E2E_Now() - FF_E2E_seFell))
endfunction

function FF_E2E_SeWinners takes nothing returns nothing
    call FF_E2E_Row("winners,page=" + I2S(FF_ES_page[GetPlayerId(GetLocalPlayer())]))
    call TimerStart(CreateTimer(), 1.0, true, function FF_E2E_SePlaying)
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " seq wait 16; shot left; end")
endfunction

// "Leave after 10 seconds" from the saved file: team 1 wins, and the client sees the winners and is out by itself.
function FF_E2E_SeObserverEnd takes nothing returns nothing
    local integer slot = 4
    call FF_E2E_SeCamera()
    call FF_E2E_SeZoom()
    // the client is on the list of the league's bots, whom the map sends out in its own way
    call SetPlayerName(GetLocalPlayer(), "Tester")
    call HeroPick_Register(CreateUnit(Player(0), 'H005', -2600.0, -300.0, 0.0), 1)
    set FF_E2E_seFell = FF_E2E_Now()
    loop
        exitwhen slot > 12
        call KillUnit(udg_base[slot])
        set slot = slot + 1
    endloop
    call FF_E2E_After(6.0, function FF_E2E_SeWinners)
endfunction

function FF_E2E_SeObserverWindow takes nothing returns nothing
    call FF_E2E_SeCamera()
    call FF_E2E_SeKey("F9")
    call FF_E2E_SeTapNav("Commands")
    call FF_E2E_SeKey("Escape")
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SeStep("wait 12")
    call FF_E2E_SePlay("observer", function FF_E2E_SeObserverEnd)
endfunction

// Takes an entry of "Camera when I watch".
function FF_E2E_SePickCamera takes string stage, integer entry, code next returns nothing
    call FF_E2E_SeKey("F9")
    call FF_E2E_SePick(78, entry)
    call FF_E2E_SeKey("F9")
    call FF_E2E_SePlay(stage, next)
endfunction

function FF_E2E_SeObserverOff takes nothing returns nothing
    call FF_E2E_SeCamera()
    call FF_E2E_SeZoom()
    call FF_E2E_SePickCamera("camera on", 1, function FF_E2E_SeObserverWindow)
endfunction

function FF_E2E_SeObserver takes nothing returns nothing
    call FF_E2E_SeCamera()
    call FF_E2E_SeShared(GetPlayerId(GetLocalPlayer()) + 1)
    call FF_E2E_SePickCamera("camera off", 0, function FF_E2E_SeObserverOff)
endfunction

// --- start "again" ---------------------------------------------------------------------------------------------

function FF_E2E_SeAgainEnd takes nothing returns nothing
    call FF_E2E_SeUsage()
    call FF_E2E_Done()
endfunction

// The table of heroes with more of them than fit: down by the wheel, up by the bar.
function FF_E2E_SeAgainTable takes nothing returns nothing
    call FF_E2E_SeTapSkins()
    call FF_E2E_SeTapNav("Custom heroes")
    call FF_E2E_SeStep("shot table-top")
    // over the middle of a picture: between two of them the wheel turns nothing
    call FF_E2E_SeStep("wheel " + FF_E2E_SeAt(575, 285) + " -9")
    call FF_E2E_SeStep("shot table-end")
    call FF_E2E_SeStep("drag " + FF_E2E_SeAt(FF_UI_PAGE_LEFT + 784, FF_UI_PAGE_TOP + 415) + " " + FF_E2E_SeAt(FF_UI_PAGE_LEFT + 784, FF_UI_PAGE_TOP + 60))
    call FF_E2E_SeStep("shot table-back")
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SePlay("table", function FF_E2E_SeAgainEnd)
endfunction

// "Reset this page" on each page with options.
function FF_E2E_SeAgainReset takes nothing returns nothing
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTap(152, 606)
    call FF_E2E_SeTapNav("End screen")
    call FF_E2E_SeTap(152, 606)
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_E2E_SeTapNav("Hotkeys")
        call FF_E2E_SeTap(152, 606)
    endif
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SeStep("wait 12")
    call FF_E2E_SePlay("reset", function FF_E2E_SeAgainTable)
endfunction

// Changes one option of a file with a row this version does not know; the runner keeps a copy of what was saved.
function FF_E2E_SeAgainChange takes nothing returns nothing
    call FF_E2E_Row("menu,asked=" + FF_E2E_Bool(FF_SE_poolAsked[1]) + ",to=" + I2S(udg_autopoolto[1]) + ",sent=" + I2S(FF_st_poolOut[1]) + ",got=" + I2S(FF_st_poolIn[udg_autopoolto[1]]))
    call FF_E2E_SeTapSettings()
    call FF_E2E_SePick(208, 1)
    call FF_E2E_SeKey("F9")
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeStep("files changed")
    call FF_E2E_SePlay("change", function FF_E2E_SeAgainReset)
endfunction

// The pool menu opens by itself and pauses the game: the runner clicks its first button until the gold is on its way.
function FF_E2E_SeAgainPool takes nothing returns nothing
    if udg_autopoolto[1] == 0 and FF_E2E_Now() < 170 then
        call FF_E2E_After(1.0, function FF_E2E_SeAgainPool)
        return
    endif
    call FF_E2E_Ok()
    call FF_E2E_After(8.0, function FF_E2E_SeAgainChange)
endfunction

function FF_E2E_SeAgainWait takes nothing returns nothing
    call FF_E2E_Row("stage,name=poolmenu,t=" + I2S(FF_E2E_Now()))
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 1000)
    set FF_E2E_phase = FF_E2E_phase + 1
    call FF_E2E_PhaseFile("WAIT " + I2S(FF_E2E_phase) + " click 0.5 0.478")
    call FF_E2E_SeAgainPool()
endfunction

function FF_E2E_SeAgain takes nothing returns nothing
    call FF_E2E_Row("vote,pool=" + I2S(FFVotePoolChoice[1]) + ",heroes=" + I2S(FFVoteHeroChoice[1]) + ",step=" + I2S(FFVoteStep[1]))
    call FF_E2E_SeShared(1)
    call FF_E2E_SeZoom()
    call FF_E2E_SeNewHero('H005', 'AHds')
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeKey("e")
    call FF_E2E_SePlay("saved keys", function FF_E2E_SeAgainWait)
endfunction

// --- start "new" -----------------------------------------------------------------------------------------------

function FF_E2E_SeNewEnd takes nothing returns nothing
    call FF_E2E_SeUsage()
    call FF_E2E_Done()
endfunction

// Gold above the reserve, by the player's own key (then F3 does nothing any more), or by F3.
function FF_E2E_SeNewPooled takes nothing returns nothing
    call FF_E2E_Row("pooled,to=" + I2S(udg_autopoolto[1]) + ",sent=" + I2S(FF_st_poolOut[1]) + ",got=" + I2S(FF_st_poolIn[udg_autopoolto[1]]))
    call FF_E2E_SeStep("wait 12")
    call FF_E2E_SePlay("end", function FF_E2E_SeNewEnd)
endfunction

function FF_E2E_SeNewPool takes nothing returns nothing
    local string key = "F3"
    call SetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD, 1000)
    call FF_E2E_SeKey("F3")
    if FF_CFG_MENU_PAGES_HOTKEYS then
        set key = "b"
        call FF_E2E_SeKey(key)
    endif
    call FF_E2E_SeStep("tap 0.5 0.510")
    call FF_E2E_SeKey(key)
    call FF_E2E_SePlay("pool", function FF_E2E_SeNewPooled)
endfunction

// How many units the client has selected, and how many of them are summons.
function FF_E2E_SeNewSelected takes nothing returns nothing
    local group g = CreateGroup()
    local unit u
    local integer n = 0
    local integer summons = 0
    call GroupEnumUnitsSelected(g, Player(0), null)
    loop
        set u = FirstOfGroup(g)
        exitwhen u == null
        call GroupRemoveUnit(g, u)
        set n = n + 1
        if IsUnitType(u, UNIT_TYPE_SUMMONED) then
            set summons = summons + 1
        endif
    endloop
    call DestroyGroup(g)
    set g = null
    call FF_E2E_Row("selected,n=" + I2S(n) + ",summons=" + I2S(summons) + ",cleared=" + FF_E2E_Bool(FF_SU_did[FF_SU_CLEAR]))
    call FF_E2E_SeNewPool()
endfunction

function FF_E2E_SeNewSummons takes nothing returns nothing
    local integer i = 0
    local unit u
    loop
        exitwhen i == 2
        set u = CreateUnit(Player(0), 'hfoo', FF_E2E_seX + 100.0 * i, FF_E2E_seY - 200.0, 270.0)
        call UnitAddType(u, UNIT_TYPE_SUMMONED)
        set i = i + 1
    endloop
    set u = null
    call DisplayTimedTextToPlayer(Player(0), 0.0, 0.0, 60.0, "this message goes away")
    call FF_E2E_SeStep("shot")
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_E2E_SeKey("l")
        call FF_E2E_SeKey("alt+n")
    else
        call FF_E2E_SeKey("F2")
        call FF_E2E_SeKey("F4")
    endif
    call FF_E2E_SePlay("summons", function FF_E2E_SeNewSelected)
endfunction

// The keys of the saved file ("Q", "W" and "E" for skills, "Num5" for an item), with a skill learned and items in every
// place. Its "Alt-Q" is left out: without the page "Hotkeys" it is the game's own key for leaving.
function FF_E2E_SeNewNoKeys takes nothing returns nothing
    local integer i = 1
    call FF_E2E_SeNewHero('H005', 'AHds')
    loop
        exitwhen i > 6
        call UnitAddItemById(FF_E2E_seHero, 'pghe')
        set i = i + 1
    endloop
    // Num 5 is the saved key of item 5, and the game's own key of item 4
    call RemoveItem(UnitItemInSlot(FF_E2E_seHero, 3))
    call SetUnitState(FF_E2E_seHero, UNIT_STATE_LIFE, 100.0)
    call SetUnitInvulnerable(FF_E2E_seHero, true)
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeKey("q")
    call FF_E2E_SeKey("w")
    call FF_E2E_SeKey("e")
    call FF_E2E_SeKey("KP_5")
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SePlay("no keys", function FF_E2E_SeNewSummons)
endfunction

// Whether the client's hero and the troop are selected.
function FF_E2E_SeKept takes nothing returns nothing
    call FF_E2E_Row("kept,hero=" + FF_E2E_Bool(IsUnitSelected(FF_E2E_seHero, Player(0))) + ",troop=" + FF_E2E_Bool(FF_E2E_seTroop != null and IsUnitSelected(FF_E2E_seTroop, Player(0))))
endfunction

// The letters of the player's keys in the chat: nothing may happen.
function FF_E2E_SeNewChat takes nothing returns nothing
    call FF_E2E_SeKept()
    call RemoveUnit(FF_E2E_seTroop)
    set FF_E2E_seTroop = null
    call ShowUnit(FF_E2E_seFriend, false)
    call ShowUnit(FF_E2E_seEnemy, false)
    call FF_E2E_SeNewHero('H005', 'AHds')
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeStep("chat gertwqdfjklbn")
    call FF_E2E_SePlay("chat", function FF_E2E_SeNewSummons)
endfunction

// The keys of the first four items: a potion, a wand for the clicked place, a rod for the clicked enemy, and the town
// portal, twice for home. A click also selects the enemy, so the next key shows that the hero is selected again, and the
// troop beside him with him.
function FF_E2E_SeNewItems takes nothing returns nothing
    call FF_E2E_SeTarget(FF_E2E_seEnemy, FF_E2E_seFriend)
    call FF_E2E_SeNewHero('H005', 'AHds')
    call UnitAddItemById(FF_E2E_seHero, 'pghe')
    call UnitAddItemById(FF_E2E_seHero, 'wneg')
    call UnitAddItemById(FF_E2E_seHero, 'stwp')
    call UnitAddItemById(FF_E2E_seHero, 'I004')
    set FF_E2E_seTroop = CreateUnit(Player(0), 'hfoo', FF_E2E_seX - 450.0, FF_E2E_seY, 0.0)
    call SelectUnit(FF_E2E_seTroop, true)
    // a potion is refused at full health
    call SetUnitState(FF_E2E_seHero, UNIT_STATE_LIFE, 100.0)
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeKey("w")
    call FF_E2E_SeKey("q")
    call FF_E2E_SeTapTarget()
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeKey("f")
    call FF_E2E_SeTapTarget()
    call FF_E2E_SeStep("wait 3")
    call FF_E2E_SeKey("d")
    call FF_E2E_SeKey("d")
    call FF_E2E_SeStep("wait 7")
    call FF_E2E_SePlay("items", function FF_E2E_SeNewChat)
endfunction

// A hero, its skill, and the player's key for the skill's place; the skills with a key of their own in the game are
// all here (FF_HK_LoadKeys). The first one with Shift held, which must not stop the key from working again.
function FF_E2E_SeCast takes integer hero, integer skill, string key, unit target, unit other returns nothing
    call FF_E2E_SeTarget(target, other)
    call FF_E2E_SeNewHero(hero, skill)
    call FF_E2E_SeStep("wait 2")
    call FF_E2E_SeKey(key)
    if skill != 'AHds' then
        call FF_E2E_SeTapTarget()
    endif
    call FF_E2E_SeStep("wait 1.5")
endfunction

function FF_E2E_SeNewCasts takes nothing returns nothing
    local unit friend = FF_E2E_seFriend
    local unit enemy = FF_E2E_seEnemy
    set FF_E2E_seCase = FF_E2E_seCase + 1
    if FF_E2E_seCase == 1 then
        call FF_E2E_SeKept()
        call FF_E2E_SeCast('H005', 'AHds', "shift+e", friend, enemy)
    elseif FF_E2E_seCase == 2 then
        call FF_E2E_SeCast('H005', 'AHds', "e", friend, enemy)
    elseif FF_E2E_seCase == 3 then
        call FF_E2E_SeCast('H005', 'AHhb', "g", friend, enemy)
    elseif FF_E2E_seCase == 4 then
        call FF_E2E_SeCast('E011', 'A0KE', "g", friend, enemy)
    elseif FF_E2E_seCase == 5 then
        call FF_E2E_SeCast('E00O', 'A044', "t", enemy, friend)
    elseif FF_E2E_seCase == 6 then
        call FF_E2E_SeCast('U003', 'A00P', "g", enemy, friend)
    elseif FF_E2E_seCase == 7 then
        call FF_E2E_SeCast('O01L', 'A006', "r", enemy, friend)
    elseif FF_E2E_seCase == 8 then
        call FF_E2E_SeCast('H036', 'A0OE', "r", enemy, friend)
    elseif FF_E2E_seCase == 9 then
        call FF_E2E_SeCast('E00P', 'A0B6', "r", enemy, friend)
    elseif FF_E2E_seCase == 10 then
        call FF_E2E_SeCast('H04Y', 'A0M2', "r", enemy, friend)
    else
        call FF_E2E_SeNewItems()
        return
    endif
    call FF_E2E_SePlay("cast", function FF_E2E_SeNewCasts)
endfunction

// Gives every key option a new key: first a clash (a key has one job), Backspace and Esc.
function FF_E2E_SeNewKeys takes nothing returns nothing
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTapNav("Hotkeys")
    // "hero.skill1" to "hero.skill4"
    call FF_E2E_SeGive(236, 117, "x")
    call FF_E2E_SeGive(236, 159, "x")
    call FF_E2E_SeGive(236, 159, "BackSpace")
    call FF_E2E_SeGive(236, 201, "Escape")
    call FF_E2E_SeGive(236, 117, "g")
    call FF_E2E_SeGive(236, 159, "e")
    call FF_E2E_SeGive(236, 201, "r")
    call FF_E2E_SeGive(236, 243, "t")
    // "hero.item1" to "hero.item6"
    call FF_E2E_SeGive(494, 117, "w")
    call FF_E2E_SeGive(730, 117, "q")
    call FF_E2E_SeGive(494, 159, "d")
    call FF_E2E_SeGive(730, 159, "f")
    call FF_E2E_SeGive(494, 201, "j")
    call FF_E2E_SeGive(730, 201, "k")
    // "key.pool", "key.summons" and "key.clear"
    call FF_E2E_SeGive(319, 337, "b")
    call FF_E2E_SeGive(730, 337, "alt+n")
    call FF_E2E_SeGive(319, 379, "l")
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SePlay("keys", function FF_E2E_SeNewCasts)
endfunction

// The Skins window, one hero ("Custom heroes"): gives the client's hero its own skins, no veil; resets it, and does it again.
function FF_E2E_SeNewHeroSkins takes nothing returns nothing
    call FF_E2E_SeTapSkins()
    call FF_E2E_SeTapNav("Custom heroes")
    call FF_E2E_SeStep("move " + FF_E2E_SeAt(FF_UI_PAGE_LEFT + 245, FF_UI_PAGE_TOP + 134))
    call FF_E2E_SeStep("shot skins-heroes")
    call FF_E2E_SeTapPage(664, 23)
    call FF_E2E_SeTapPage(209, 93)
    call FF_E2E_SeTapPage(699, 24)
    call FF_E2E_SeTapPage(209, 93)
    call FF_E2E_SeStep("shot skins-one")
    call FF_E2E_SeTapPage(50, 24)
    call FF_E2E_SeStep("shot skins-ticks")
    call FF_E2E_SeTap(988, 606)
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_E2E_SePlay("hero skins", function FF_E2E_SeNewKeys)
    else
        call FF_E2E_SePlay("hero skins", function FF_E2E_SeNewNoKeys)
    endif
endfunction

// The Skins window, all heroes ("General"): puts the veil of the map team on ("skin.veil"), tries the locked wreath on and
// takes it off, hides the others' skins ("skin.others").
function FF_E2E_SeNewSkins takes nothing returns nothing
    call FF_E2E_SeNewHero('H005', 'AHds')
    call FF_E2E_SeTapSkins()
    call FF_E2E_SeStep("shot skins-general")
    call FF_E2E_SeTapPage(453, 93)
    call FF_E2E_SeTapPage(575, 93)
    call FF_E2E_SeStep("shot skins-locked")
    call FF_E2E_SeTapPage(704, 467)
    call FF_E2E_SeStep("shot skins-try")
    call FF_E2E_SeTapPage(704, 467)
    call FF_E2E_SeTap(60, 606)
    call FF_E2E_SeTapNav("How it works")
    call FF_E2E_SeStep("shot skins-help")
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SeStep("shot skins-worn")
    call FF_E2E_SePlay("skins", function FF_E2E_SeNewHeroSkins)
endfunction

// Changes every option of the page "Game": the zoom, then "camera.observer", "pool.menu", "pool.keep", "vote.pool" and
// "vote.heroes". Then "endscreen.show" on the page "End screen".
function FF_E2E_SeNewOptions takes nothing returns nothing
    call FF_E2E_SeZoom()
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTapNav("Game")
    call FF_E2E_SeStep("drag " + FF_E2E_SeAt(840, 149) + " " + FF_E2E_SeAt(960, 149))
    call FF_E2E_SePick(78, 1)
    call FF_E2E_SeTapPage(482, 185)
    call FF_E2E_SePick(208, 2)
    call FF_E2E_SePick(296, 1)
    call FF_E2E_SePick(338, 2)
    call FF_E2E_SeTapNav("End screen")
    call FF_E2E_SePick(36, 1)
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SePlay("options", function FF_E2E_SeNewSkins)
endfunction

function FF_E2E_SeNewWait takes nothing returns nothing
    if not FFR4_PoolingAllowed() then
        call FF_E2E_After(1.0, function FF_E2E_SeNewWait)
        return
    endif
    // the pool menu of a player who has not chosen it must stay away; it has its moment now
    call FF_E2E_After(3.0, function FF_E2E_SeNewOptions)
endfunction

// Scrolls the open text to its end; the pictures <name>-top, -end and -still show it, the last one after more turns.
function FF_E2E_SeScroll takes string name returns nothing
    call FF_E2E_SeStep("shot " + name + "-top")
    call FF_E2E_SeStep("wheel " + FF_E2E_SeAt(600, 300) + " -60")
    call FF_E2E_SeStep("shot " + name + "-end")
    call FF_E2E_SeStep("wheel " + FF_E2E_SeAt(600, 300) + " -5")
    call FF_E2E_SeStep("shot " + name + "-still")
endfunction

// Every page, and the lists of "What's new" down to the last line.
function FF_E2E_SeNewPages takes nothing returns nothing
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTapNav("End screen")
    call FF_E2E_SeStep("shot end-screen")
    if FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_E2E_SeTapNav("Hotkeys")
    endif
    call FF_E2E_SeTapNav("Commands")
    call FF_E2E_SeStep("shot commands")
    call FF_E2E_SeTapNav("Credits")
    call FF_E2E_SeTapNav("What's new")
    call FF_E2E_SeScroll("news-newest")
    if FF_NEWS_LISTS > 1 then
        call FF_E2E_SeTap(614, 114)
        call FF_E2E_SeScroll("news-stable")
    endif
    call FF_E2E_SeTapNav("Game")
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SePlay("pages", function FF_E2E_SeNewWait)
endfunction

// Opens and closes the window in every way, the Skins window by its button and F8, and tries what is not ready: the
// grey page, and the place of a hidden one.
function FF_E2E_SeNewWindow takes nothing returns nothing
    call FF_E2E_Row("vote,pool=" + I2S(FFVotePoolChoice[1]) + ",heroes=" + I2S(FFVoteHeroChoice[1]) + ",step=" + I2S(FFVoteStep[1]))
    call FF_E2E_SeShared(1)
    call FF_E2E_SeZoom()
    call FF_E2E_SeNewHero('H005', 'AHds')
    call FF_E2E_SeStep("shot")
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeTapSettings()
    call FF_E2E_SeKey("F9")
    call FF_E2E_SeKey("F9")
    call FF_E2E_SeKey("F9")
    call FF_E2E_SeKey("Escape")
    call FF_E2E_SeTapSkins()
    call FF_E2E_SeKey("F8")
    call FF_E2E_SeTapSettings()
    if not FF_CFG_MENU_PAGES_HOTKEYS then
        call FF_E2E_SeTapNav("Hotkeys")
    endif
    call FF_E2E_SeTapNav("Library")
    call FF_E2E_SeTap(988, 606)
    call FF_E2E_SePlay("window", function FF_E2E_SeNewPages)
endfunction

// --- start -----------------------------------------------------------------------------------------------------

function FF_E2E_SeAdd takes integer a, integer b, integer c, integer d returns nothing
    call FF_SK_AddHero(a)
    call FF_SK_AddHero(b)
    call FF_SK_AddHero(c)
    call FF_SK_AddHero(d)
endfunction

// As if the map had 32 heroes more, for a player with own skins (the start "again"); before the Skins window is made.
function FF_E2E_SeMoreHeroes takes nothing returns nothing
    local integer hero = FF_SK_heroes
    call DestroyTimer(GetExpiredTimer())
    if FF_SF_Text() == FF_SF_MARK then
        return
    endif
    call FF_E2E_SeAdd('hfoo', 'hkni', 'hrif', 'hmtm')
    call FF_E2E_SeAdd('hgyr', 'hgry', 'hmpr', 'hsor')
    call FF_E2E_SeAdd('hmtt', 'hspt', 'hdhw', 'hpea')
    call FF_E2E_SeAdd('opeo', 'ogru', 'ohun', 'ocat')
    call FF_E2E_SeAdd('okod', 'owyv', 'orai', 'otau')
    call FF_E2E_SeAdd('oshm', 'odoc', 'ospw', 'otbr')
    call FF_E2E_SeAdd('ugho', 'uabo', 'umtw', 'ucry')
    call FF_E2E_SeAdd('ugar', 'uban', 'unec', 'uobs')
    loop
        exitwhen hero == FF_SK_heroes
        set hero = hero + 1
        set FF_SF_now[hero] = ""
        set FF_SF_kept[hero] = ""
    endloop
endfunction

// The vote's questions pause the game: each one asks the runner for the click that answers it ("Allow Pooling", then
// "All Pick").
function FF_E2E_SeOnVote takes nothing returns nothing
    if FFVoteStep[1] >= 3 or FFVoteKind == 0 then
        call FF_E2E_PhaseFile("OK 2")
    elseif FFVoteStep[1] == 2 then
        call FF_E2E_PhaseFile("WAIT 2 click 0.5 0.574")
    else
        call FF_E2E_PhaseFile("WAIT 1 click 0.5 0.542")
    endif
endfunction

// Runs while the map loads: answers the host's game-type dialog with "Public Game", and then the vote.
function FF_E2E_HostClick takes nothing returns string
    local trigger t = CreateTrigger()
    set FF_E2E_phase = 2
    call TimerStart(CreateTimer(), 0.20, false, function FF_E2E_SeMoreHeroes)
    call FFVote_EnsureInit()
    call TriggerRegisterDialogEvent(t, udg_dlg_mode[1])
    call TriggerRegisterDialogEvent(t, FFVoteDlg[1])
    call TriggerAddAction(t, function FF_E2E_SeOnVote)
    set t = null
    return FF_E2E_DefaultHostClick()
endfunction

function FF_E2E_Scenario takes nothing returns nothing
    call FF_E2E_SeSetUp()
    if GetPlayerId(GetLocalPlayer()) > 11 then
        call FF_E2E_SeObserver()
    elseif FileIO_Read("ff-settings.txt") == null then
        call FF_E2E_SeNewWindow()
    else
        call FF_E2E_SeAgain()
    endif
endfunction
