-- Pub no-pool (pooling.pub_open_s = -1): pooling never opens, and item-sharing bypasses are blocked:
-- hero drop, packhorse recipe-combine laundering, packhorse buying stel/tkno/tgxp, and overflow random boots.
-- The owner's own hero can still pick up items bought or dropped by their own packhorse.
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(20)
T.pickHeroes()

local h1 = udg_herO[1]
local h2 = udg_herO[2]
local shop = T.unit(13, "n002")
local pack1 = T.unit(1, "hrdh")

T.check("no-pool Pub: PBI is active and pooling stays locked past 230 s", function()
    T.eq(PBI_Active(), true, "PBI_Active")
    T.advance(260)
    T.eq(FFR4_PoolingAllowed(), false, "FFR4_PoolingAllowed")
    T.eq(udg_autopoool_allowed, false, "udg_autopoool_allowed")
    T.eq(IsMapFlagSet(MAP_LOCK_RESOURCE_TRADING), true, "MAP_LOCK_RESOURCE_TRADING")
end)

T.check("hero drop: ally cannot pick up a bought item", function()
    local it = T.buyItem(h1, shop, "prvt")
    T.eq(GetItemUserData(it), 1, "bound to slot 1")
    UnitRemoveItem(h1, it)
    T.eq(T.orderTargetItem(h2, it), "stop", "ally smart pickup stopped")
    T.eq(T.orderTargetItem(h2, it, 851981), "stop", "explicit Get Item stopped")
    T.eq(T.orderTargetItem(h2, it, 851983), nil, "explicit Attack order passes")
    T.eq(T.orderTargetItem(h1, it, 851981), nil, "owner Get Item passes")
    T.eq(T.pickupItem(h2, it), false, "ally pickup ejected")
    T.eq(T.pickupItem(h1, it), true, "owner can pick back up")
    RemoveItem(it)
end)

T.check("packhorse recipe combine: combined item stays bound to packhorse owner", function()
    T.buyItem(pack1, shop, "I00Z")
    T.buyItem(pack1, shop, "I001")
    T.buyItem(pack1, shop, "prvt")
    T.buyItem(pack1, shop, "pmna")
    local combined = GetItemOfTypeFromUnitBJ(pack1, T.id("I012"))
    T.ok(combined ~= nil, "packhorse combined miRaculix Amulett (I012)")
    T.eq(GetItemUserData(combined), 1, "combined item bound to slot 1")
    UnitRemoveItem(pack1, combined)
    T.eq(T.orderTargetItem(h2, combined), "stop", "ally order on combined item stopped")
    T.eq(T.pickupItem(h2, combined), false, "ally cannot pick up combined item")
    T.eq(T.pickupItem(h1, combined), true, "owner hero can pick up combined item")
    RemoveItem(combined)
end)

T.check("packhorse buying stel/tkno/tgxp: recreated ground items stay bound", function()
    for _, code in ipairs({ "stel", "tkno", "tgxp" }) do
        bj_lastCreatedItem = nil
        T.buyItem(pack1, shop, code)
        local dropped = bj_lastCreatedItem
        T.ok(dropped ~= nil and GetItemTypeId(dropped) == T.id(code), code .. " recreated on ground")
        T.eq(GetItemUserData(dropped), 1, code .. " bound to slot 1")
        T.eq(T.orderTargetItem(h2, dropped), "stop", "ally order on " .. code .. " stopped")
        T.eq(T.pickupItem(h2, dropped), false, "ally pickup of " .. code .. " ejected")
        RemoveItem(dropped)
    end
end)

T.check("random boots overflow drop stays bound to hero owner", function()
    -- Fill all 6 slots on h1 so FF_GiveRandomBoots drops boots on the ground.
    local fillers = {}
    for i = 1, 6 do fillers[i] = T.buyItem(h1, shop, "rat9") end
    local lastBefore = bj_lastCreatedItem
    -- CreateItem inside FF_GiveRandomBoots doesn't set bj_lastCreatedItem, so hook CreateItem briefly.
    local origCreate = CreateItem
    local droppedBoots = nil
    CreateItem = function(id, x, y)
        local it = origCreate(id, x, y)
        if id == T.id("bspd") then droppedBoots = it end
        return it
    end
    FF_GiveRandomBoots(h1)
    CreateItem = origCreate
    T.ok(droppedBoots ~= nil, "overflow boots created")
    T.eq(GetItemUserData(droppedBoots), 1, "overflow boots bound to slot 1")
    T.eq(T.pickupItem(h2, droppedBoots), false, "ally cannot pick up overflow boots")
    RemoveItem(droppedBoots)
    for i = 1, 6 do RemoveItem(fillers[i]) end
end)

T.flush()
