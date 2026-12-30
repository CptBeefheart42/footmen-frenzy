-- All Pick (Public game): every hero in play is for sale to everyone in the nine taverns of the tavern area, and the
-- team rules still hold: one Transmute and one Carry hero per team, refused with the reason when bought anyway.
-- Default lobby: slots 1 and 2 are team 1, slot 4 is team 2.
local M = require("modes")
M.boot()
M.startPub(false, "AP")
M.untilStarted(12)
T.advance(1)

local function ofKind(kind)
    local out = {}
    for i = 1, udg_total_hero_count do
        local id = udg_hero_type[i]
        if HeroPick_InPlay(id) and HeroPick_KindOf(id) == kind then out[#out + 1] = id end
    end
    return out
end
local function shopOf(id)
    for i = 13, 21 do
        if M.stocks(udg_real_shop[i], T.str(id)) then return udg_real_shop[i] end
    end
end
local function buy(slot, id) return T.buyUnit(T.unitsOf(slot, "h01G")[1], shopOf(id), T.str(id)) end

local transmutes, carries = ofKind(HeroPick_KIND_TRANSMUTE), ofKind(HeroPick_KIND_CARRY)
T.check("All Pick sells every transmute and carry", function()
    T.ok(#transmutes >= 2 and #carries >= 2, "two of each in play")
    for _, id in ipairs(transmutes) do T.ok(shopOf(id) ~= nil, "for sale: " .. T.str(id)) end
    for _, id in ipairs(carries) do T.ok(shopOf(id) ~= nil, "for sale: " .. T.str(id)) end
end)

buy(1, transmutes[1])
T.advance(1)
buy(2, transmutes[2])
T.advance(1)
T.check("a second transmute for team 1 is refused", function()
    T.eq(GetUnitTypeId(udg_herO[1]), transmutes[1], "slot 1 has the first transmute")
    T.eq(udg_herO[2], nil, "slot 2 has no hero")
    T.eq(T.saw(2, "already has its Transmute hero"), 1, "slot 2 is told why")
end)

buy(2, carries[1])
T.advance(1)
T.check("after the refusal slot 2 picks a carry", function()
    T.eq(GetUnitTypeId(udg_herO[2]), carries[1], "slot 2 has the carry")
end)

T.check("a second carry for team 1 is refused by the core; team 2 may still take one", function()
    T.ok(HeroPick_HeroRefusal(1, carries[2]):find("already has its Carry hero", 1, true), "team 1: refused")
    T.eq(HeroPick_HeroRefusal(2, carries[2]), "", "team 2: allowed")
end)

buy(4, carries[1])
T.advance(1)
T.check("All Pick: another team may take a hero already picked", function()
    T.eq(GetUnitTypeId(udg_herO[4]), carries[1], "slot 4 has the same carry as slot 2")
end)
