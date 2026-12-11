-- Mass-start ally hero pick (799X, shared team tavern): replaces the old 120 s forced random auto-hero.
--   - Before mass: a leaver without a hero has no tavern/wisp; selecting the tavern does not open ally-pick.
--   - At mass start: unpicked slots with a living base and an active human teammate (both AFK and leavers)
--     open for teammates via clicking the Hero Tavern or typing `-pick` (respecting SD/Carry/1-hero/5-food rules).
--   - No random fallback: if nobody picks for an unpicked slot, it stays without a hero.
--   - Destroying a leaver's base closes their ally-pick eligibility and removes their wisp/tavern.
local M = require("modes")
local lobby = {
    [1] = { name = "AllyPickOne" },
    [2] = { name = "LeaverTwo" },
    [3] = { name = "AfkThree" },
    [4] = { name = "EnemyFour" },
    [5] = { name = "EnemyFive" },
}
T.lobby(lobby)

local teamMsgs = {}
local origTeamDisplay = DisplayTimedTextToForce
function DisplayTimedTextToForce(f, dur, msg)
    if msg and msg:find("Hero Pick:", 1, true) then
        teamMsgs[#teamMsgs + 1] = msg
    end
    if origTeamDisplay then return origTeamDisplay(f, dur, msg) end
end

T.boot()
T.advance(2)
M.pick("inhouse")
M.pickPrivateColos("off")
T.advance(5)

-- Slot 1 picks a carry hero before mass (if one is in team 1's SD pool; otherwise first available hero).
local t1 = DraftShop[1]
local firstHero = M.heroesIn(t1)[1]
local pickedCarry = false
for _, h in ipairs(M.heroesIn(t1)) do
    local idx = FFR_Index(FourCC(h))
    if idx and idx > 0 and udg_hero_category[idx] >= 12 then
        firstHero = h
        pickedCarry = true
        break
    end
end
T.ok(T.buyUnit(T.unitsOf(1, "eTWP")[1], t1, firstHero), "slot 1 picks " .. tostring(firstHero))
T.advance(2)
if pickedCarry then
    T.check("carry pick by slot 1 locks team 1's carry limit", function()
        T.eq(CarryTav_locked[1], true, "team 1 carry tavern locked")
    end)
end

-- Slot 2 leaves before mass without picking a hero (base survives because slot 1 & 3 are still active).
T.leave(2)
T.advance(2)

-- Before mass, selecting the tavern or typing -pick must NOT open ally-pick.
T.select(1, DraftShop[1])
T.chat(1, "-pick")
T.advance(1)

T.check("before mass: leaver slot 2 has no wisp, ally-pick is closed", function()
    T.eq(FF_AutoPick_allyOpen, false, "ally-pick closed before mass")
    T.eq(udg_leave_or_votekick[2], true, "slot 2 marked as leaver")
    T.ok(udg_base[2] ~= nil, "slot 2 base survived")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "no wisp for leaver before mass")
    T.eq(#T.buttons(1), 0, "no ally-pick dialog before mass")
    T.eq(udg_herO[2], nil, "slot 2 has no hero")
    T.eq(udg_herO[3], nil, "slot 3 has no hero")
end)

-- Wait for mass to actually start.
local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.advance(1)

T.check("at mass start: ally-pick opens without forcing random heroes", function()
    T.eq(FF_AutoPick_allyOpen, true, "ally-pick opened at mass start")
    T.eq(udg_herO[2], nil, "no forced random hero for leaver slot 2")
    T.eq(udg_herO[3], nil, "no forced random hero for AFK slot 3")
    T.eq(udg_herO[4], nil, "no forced random hero for enemy slot 4")
    T.ok(T.unitsOf(2, "eTWP")[1] ~= nil, "leaver slot 2 wisp spawned at mass start")
    T.ok(T.unitsOf(3, "eTWP")[1] ~= nil, "AFK slot 3 wisp still present")
    T.ok(#teamMsgs >= 2, "team announcements sent for unpicked teammates")
end)

-- Teammate slot 1 clicks Team 1's Hero Tavern: with 2 unpicked teammates, ally chooser opens first.
T.select(1, DraftShop[1])
T.advance(0.1)
local chooserBtns = T.buttons(1)
T.check("selecting Hero Tavern with 2 unpicked allies opens ally chooser", function()
    T.ok(#chooserBtns >= 3, "ally chooser has 2 allies + Cancel")
end)
T.click(1, "LeaverTwo")
T.advance(0.1)
local heroBtns = T.buttons(1)
local chosenHeroId = FF_AP_btnHero[1 * 16 + 1]
T.check("choosing LeaverTwo opens hero list respecting Carry limit", function()
    T.ok(#heroBtns >= 2, "hero dialog has hero buttons")
    T.ok(chosenHeroId ~= 0, "first hero button has a valid hero id")
    if pickedCarry then
        for _, label in ipairs(heroBtns) do
            T.ok(not label:find("[Carry]", 1, true), "no carry hero offered after carry lock: " .. label)
        end
    end
end)
T.click(1, FF_AP_btn[1 * 16 + 1])
T.advance(2)

T.check("teammate dialog pick for leaver slot 2 follows normal tavern and no-abuse rules", function()
    T.ok(udg_herO[2] ~= nil, "slot 2 received a hero")
    T.eq(GetUnitTypeId(udg_herO[2]), chosenHeroId, "slot 2 received the chosen hero")
    T.eq(udg_tp_kill[2], true, "slot 2 marked as picked")
    T.eq(T.unitsOf(2, "eTWP")[1], nil, "slot 2 wisp removed after pick")
    T.eq(GetPlayerState(T.player(1), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "slot 1 food cap unchanged (5)")
    T.eq(GetPlayerState(T.player(2), PLAYER_STATE_RESOURCE_FOOD_CAP), 5, "slot 2 food cap unchanged (5)")
    -- No abuse: slot 1 (5/5 food) and slot 2 (5/5 food) cannot buy a second hero.
    local another = M.heroesIn(DraftShop[1])[1]
    T.eq(T.buyUnit(udg_herO[1], DraftShop[1], another), nil, "slot 1 cannot buy a second hero (5 food)")
    T.eq(T.buyUnit(udg_herO[2], DraftShop[1], another), nil, "slot 2 cannot buy a second hero (5 food)")
    -- Enemy slot 4 cannot use -pick without having picked their own hero first.
    T.chat(4, "-pick")
    T.advance(0.1)
    T.eq(#T.buttons(4), 0, "unpicked player cannot open ally-pick dialog before picking own hero")
end)

-- If slot 3 leaves and allies destroy slot 3's base, slot 3 loses ally-pick eligibility and team 1's tavern closes.
T.leave(3)
T.advance(2)
T.ok(T.unitsOf(3, "eTWP")[1] ~= nil, "slot 3 wisp stays open while base is alive")
udg_base[3] = nil
T.advance(1)

T.check("destroying a leaver's base closes their ally-pick tavern and wisp", function()
    T.eq(FF_AutoPick_AllyEligible(3), false, "slot 3 no longer eligible without base")
    T.eq(T.unitsOf(3, "eTWP")[1], nil, "slot 3 wisp removed")
    T.eq(DraftShop[1], nil, "team 1 tavern closed once no unpicked eligible slots remain")
end)

-- Advance well past 120 s (and past the old 2m timer): enemy slot 4 still has no forced random hero.
T.advance(60)
T.check("no forced random fallback even well past 120 s", function()
    T.eq(udg_herO[4], nil, "slot 4 still has no hero if nobody picks")
end)

T.check("random hero pick does not grant bonus Boots of Speed", function()
    local origCreate = CreateItem
    local gaveBoots = false
    CreateItem = function(id, x, y)
        if id == T.id("bspd") then gaveBoots = true end
        return origCreate(id, x, y)
    end
    local heroId = M.heroesIn(DraftShop[2])[1] or udg_hero_type[1]
    FF_AP_AssignHero(5, 4, heroId, true)
    T.advance(0.5)
    CreateItem = origCreate
    T.eq(gaveBoots, false, "no ground bspd created on random hero")
    local h4 = udg_herO[4] or bj_lastCreatedUnit
    T.ok(h4 ~= nil, "random hero assigned to slot 4")
    for s = 0, 5 do
        local it = UnitItemInSlot(h4, s)
        T.ok(it == nil or GetItemTypeId(it) ~= T.id("bspd"), "slot " .. s .. " has no bonus Boots of Speed")
    end
end)
