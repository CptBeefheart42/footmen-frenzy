-- Hero lifecycle in 9v3: -swap, -repick (AR & item/once/no-same-hero guards), -zoom (single slider,
-- req: REQ-HERO-002 REQ-HERO-004 REQ-HERO-005
-- clamping, fog, lock toggle), level-scaled revive timers + autorevive, hero bounty scaling, and
-- per-team creep count limits with gold refunds.
local M = require("modes")

local function countTexts(slot, needle)
    local n = 0
    for _, msg in ipairs(T.texts(slot)) do
        if msg:find(needle, 1, true) then n = n + 1 end
    end
    return n
end

-- Boot Pub AR so both -repick and -swap are enabled immediately after heroes are dealt.
M.boot()
M.startPub(false, "AR")
T.advance(3)

-- 1. -zoom: single zoom_Init slider, clamping 1400..4500, single chat line, FARZ=10000, lock toggle.
T.check("zoom initializes once, clamps 1400..4500, sets FARZ=10000, and toggles lock cleanly", function()
    T.eq(T.frameCount("MiniFootsZoomSlider"), 1, "exactly one MiniFootsZoomSlider created")
    T.chat(1, "-z 2500")
    T.eq(math.floor(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)), 2500, "-z 2500 sets distance 2500")
    T.eq(math.floor(GetCameraField(CAMERA_FIELD_FARZ)), 10000, "FARZ set to 10000")
    T.eq(countTexts(1, "New zoom level: 2500"), 1, "single zoom_Init prints message once")
    T.chat(1, "-z 500")
    T.eq(math.floor(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)), 1400, "-z 500 clamps to 1400")
    T.chat(1, "-zoom 9999")
    T.eq(math.floor(GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)), 4500, "-zoom 9999 clamps to 4500")
    T.ok(not zoom__sliderLocked[0], "slider starts unlocked")
    T.clickFrame(1, zoom__lockButton)
    T.ok(zoom__sliderLocked[0], "lock button locks slider")
    T.ok(not BlzFrameGetEnable(zoom__slider), "locked slider is disabled")
    T.clickFrame(1, zoom__lockButton)
    T.ok(not zoom__sliderLocked[0], "second click unlocks slider")
    T.ok(BlzFrameGetEnable(zoom__slider), "unlocked slider is enabled")
end)

-- 2. -repick in AR: denied without all starting items, succeeds with all starting items and never
--    redraws the outgoing hero (HeroPick_DrawNot), denied a second time.
T.check("AR -repick requires all starting items, never redraws same hero, and works only once", function()
    local h1 = udg_herO[1]
    T.ok(h1 ~= nil, "seat 1 dealt an AR hero")
    local origType = GetUnitTypeId(h1)

    -- Remove one starting item ('stwp') -> -repick must be refused.
    local tp = GetItemOfTypeFromUnitBJ(h1, T.id("stwp"))
    T.ok(tp ~= nil, "hero has starting Town Portal")
    RemoveItem(tp)
    T.chat(1, "-repick")
    T.eq(udg_herO[1], h1, "-repick refused when missing starting item")
    T.ok(not udg_repicked[1], "udg_repicked[1] stays false after refused repick")

    -- Restore 'stwp' -> -repick succeeds and must draw a different hero rawcode.
    UnitAddItemById(h1, T.id("stwp"))
    T.chat(1, "-repick")
    local h1New = udg_herO[1]
    T.ok(h1New ~= nil and h1New ~= h1, "seat 1 received a new hero unit")
    T.ok(GetUnitTypeId(h1New) ~= origType, "AR -repick never redraws outgoing hero rawcode")
    T.ok(udg_repicked[1], "udg_repicked[1] set true")

    -- Second -repick must be refused.
    T.chat(1, "-repick")
    T.eq(udg_herO[1], h1New, "second -repick refused")
end)

-- 3. -swap: two-party dialog handshake swaps heroes, owners, udg_herO, udg_picked_hero, and blocks second swap.
T.check("-swap exchanges heroes & ownership between teammates via mutual dialog confirmation and is one-time", function()
    local h1 = udg_herO[1]
    local h2 = udg_herO[2]
    T.ok(h1 ~= nil and h2 ~= nil, "seats 1 and 2 both have heroes")
    -- Cancel clears swap request.
    T.chat(1, "-swap")
    T.click(1, udg_dlg_swap_btn_3[1])
    T.eq(udg_swapto[1], 0, "cancel clears udg_swapto")

    -- Seat 1 requests swap with seat 2 (ally 1), seat 2 accepts by clicking seat 1 (ally 1).
    T.chat(1, "-swap")
    T.click(1, udg_dlg_swap_btn_1[1])
    T.eq(udg_swapto[1], 2, "seat 1 swap target recorded as seat 2")
    T.eq(udg_herO[1], h1, "hero not swapped before ally confirms")

    T.chat(2, "-swap")
    T.click(2, udg_dlg_swap_btn_1[2])
    T.eq(udg_herO[1], h2, "seat 1 now holds seat 2's former hero")
    T.eq(udg_herO[2], h1, "seat 2 now holds seat 1's former hero")
    T.eq(GetOwningPlayer(h2), Player(0), "hero 2 owner transferred to Player(0)")
    T.eq(GetOwningPlayer(h1), Player(1), "hero 1 owner transferred to Player(1)")
    T.ok(udg_swapped[1] and udg_swapped[2], "both seats marked swapped")

    -- Second swap attempt refused.
    T.chat(1, "-swap")
    T.eq(udg_swapto[1], 0, "already-swapped player cannot initiate another swap")
end)

-- 4. Revive handicap brackets (Lv 1/5/8/10/14/18) and 10s autorevive order.
T.check("hero death sets level-scaled revive handicap and triggers autorevive after 10s", function()
    local h = udg_herO[1]
    local brackets = {
        { 1, 0.10 }, { 5, 0.20 }, { 8, 0.30 }, { 10, 0.50 }, { 14, 0.85 }, { 18, 1.10 },
    }
    for _, b in ipairs(brackets) do
        local lvl, want = b[1], b[2]
        h.alive = true
        h.life = h.maxLife
        SetHeroLevel(h, lvl, false)
        T.kill(h, udg_herO[4])
        local got = GetPlayerHandicapReviveTime(Player(0))
        T.ok(math.abs(got - want) < 0.001, "Lv" .. lvl .. " revive handicap == " .. want .. " (got " .. tostring(got) .. ")")
    end
    -- Verify autorevive issues "revive" on Player 0's townhall 10s after death.
    local base = udg_base[1]
    local before = 0
    for _, o in ipairs(base.orders or {}) do if o == "revive" then before = before + 1 end end
    T.advance(10.5)
    local after = 0
    for _, o in ipairs(base.orders or {}) do if o == "revive" then after = after + 1 end end
    T.ok(after > before, "Trig_autorevive issued 'revive' order on townhall after 10s")
end)

-- 5. Hero bounty scaling on level-up (standard 1.0x hero 'H005' and 1.5x hero 'H00T').
T.check("hero bounty scales with level and hero multiplier with 0 dice", function()
    local std = CreateUnit(Player(0), T.id("H005"), 0, 0, 0)
    local hi = CreateUnit(Player(0), T.id("H00T"), 0, 0, 0)
    SetHeroLevel(std, 10, false)
    T.eq(BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE), 250, "H005 Lv10 bounty = 250")
    T.eq(BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_NUMBER_OF_DICE), 0, "0 dice")
    SetHeroLevel(std, 18, false)
    T.eq(BlzGetUnitIntegerField(std, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE), 500, "H005 Lv18 bounty = 500")
    SetHeroLevel(hi, 10, false)
    T.eq(BlzGetUnitIntegerField(hi, UNIT_IF_GOLD_BOUNTY_AWARDED_BASE), 375, "H00T Lv10 bounty = 250 * 1.5 = 375")
    RemoveUnit(std)
    RemoveUnit(hi)
end)

-- 6. Creep count limits: team-shared cap, gold refund on overflow, enemy unaffected, death frees slot.
T.check("per-team creep caps remove excess buys, refund gold, spare enemies, and free slots on death", function()
    local shop = M.neutral("n00R")[1]
    T.ok(shop ~= nil, "Creep Shop n00R exists")
    -- Cap 2 for Turtle ('n00Q', sim ulba=250): P1 buys 1, P2 (ally) buys 1 -> both kept; P1 buys 3rd -> removed + refunded.
    local tA = T.buyUnit(udg_herO[1], shop, "n00Q")
    local tB = T.buyUnit(udg_herO[2], shop, "n00Q")
    T.ok(tA.alive and tB.alive, "team 1 can hold 2 Turtles across allies")
    local gBefore = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
    local tC = T.buyUnit(udg_herO[1], shop, "n00Q")
    T.ok(not tC.alive, "3rd Turtle on team 1 removed")
    T.eq(GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD) - gBefore, 250, "overflow Turtle refunded")

    -- Enemy team (Team 2) buys from Team 2's own Creep Shop (avoiding Team 1's corner deathzone) and is unaffected by Team 1's cap.
    local shopT2 = M.neutral("n00R")[2]
    T.ok(shopT2 ~= nil, "Team 2 Creep Shop n00R exists")
    local tEnemy = T.buyUnit(udg_herO[4], shopT2, "n00Q")
    T.ok(tEnemy.alive, "enemy team can still buy Turtle when Team 1 is at cap")

    -- Killing one Team 1 Turtle frees a slot for Team 1.
    T.kill(tA, udg_herO[4])
    local tD = T.buyUnit(udg_herO[1], shop, "n00Q")
    T.ok(tD.alive, "killing a Turtle frees Team 1's cap slot")
end)
