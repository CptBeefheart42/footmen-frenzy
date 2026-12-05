-- Pooling-allowed Pub (voted Pool): PBI is off, so allies can drop, pass, and combine items
-- freely without being blocked by the no-pool item-binding rules.
local M = require("modes")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(2)
M.startPub(true, "SD")
T.advance(10)
T.pickHeroes()

local h1 = udg_herO[1]
local h2 = udg_herO[2]
local shop = T.unit(13, "n002")
local pack1 = T.unit(1, "hrdh")

T.check("pooling-allowed Pub: PBI is inactive", function()
    T.eq(PBI_Active(), false, "PBI_Active")
end)

T.check("pooling-allowed Pub: ally can pick up dropped hero item", function()
    local it = T.buyItem(h1, shop, "prvt")
    T.eq(GetItemUserData(it), 0, "item stays unbound")
    UnitRemoveItem(h1, it)
    T.eq(T.orderTargetItem(h2, it), nil, "ally pickup order not stopped")
    T.eq(T.pickupItem(h2, it), true, "ally picks up item")
    RemoveItem(it)
end)

T.check("pooling-allowed Pub: ally can pick up packhorse-bought item", function()
    local it = T.buyItem(pack1, shop, "pmna")
    T.eq(GetItemUserData(it), 0, "packhorse item stays unbound")
    UnitRemoveItem(pack1, it)
    T.eq(T.pickupItem(h2, it), true, "ally picks up packhorse item")
    RemoveItem(it)
end)

T.check("enabling no-pool binds items already held before the switch", function()
    local preItem = T.buyItem(h1, shop, "prvt")
    T.eq(GetItemUserData(preItem), 0, "held item starts unbound while pooling is on")
    FFR4NoPool = true
    FFR4_LockPooling()
    T.eq(PBI_Active(), true, "PBI active after switch")
    T.eq(GetItemUserData(preItem), 1, "pre-switch held item bound to slot 1")
    UnitRemoveItem(h1, preItem)
    T.eq(T.orderTargetItem(h2, preItem, "smart"), "stop", "ally pickup order on pre-switch item stopped")
    T.eq(T.orderTargetItem(h2, preItem, "attack"), nil, "ally attack order on pre-switch item allowed")
    T.eq(T.pickupItem(h2, preItem), false, "ally pickup of pre-switch item ejected")
    T.eq(T.pickupItem(h1, preItem), true, "owner can pick back up pre-switch item")
    RemoveItem(preItem)
end)

T.flush()
