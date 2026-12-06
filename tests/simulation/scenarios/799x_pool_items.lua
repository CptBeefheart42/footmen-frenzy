-- Standard Pub with pooling allowed (pub_open_s = 230): PBI is off, so allies can drop, pass, and combine items
-- freely without being blocked by the no-pool item-binding rules.
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [3] = { name = "Charlie#3333" },
          [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(20)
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

T.check("enabling no-pool binds inventory to its current holder", function()
    local held = T.buyItem(h1, shop, "prvt")
    local packItem = T.buyItem(pack1, shop, "pmna")
    T.eq(GetItemUserData(held), 0, "held before lock and unbound")
    T.eq(GetItemUserData(packItem), 0, "packhorse item starts unbound")
    UnitRemoveItem(h1, held)
    T.eq(T.pickupItem(h2, held), true, "legal transfer while pooling is open")
    FFR4NoPool = true
    FFR4_LockPooling()
    T.eq(GetItemUserData(held), 2, "current holder owns the transferred item")
    T.eq(GetItemUserData(packItem), 1, "packhorse inventory also bound")
    UnitRemoveItem(h2, held)
    T.eq(T.orderTargetItem(h1, held), "stop", "former holder cannot take it")
    T.eq(T.pickupItem(h1, held), false, "foreign pickup rejected")
    T.eq(T.pickupItem(h2, held), true, "current owner can recover it")
    RemoveItem(held)
    RemoveItem(packItem)
end)

T.flush()
