--- Check handoffs under both the Public timer and the bot gold lock.
return function()
    local first, ally = udg_herO[1], udg_herO[2]
    local pack, shop = T.unit(1, "hrdh"), T.unit(13, "n002")
    T.check("allies can pass hero and packhorse purchases both ways", function()
        for _, buyer in ipairs({first, pack}) do
            local gear = T.buyItem(buyer, shop, "prvt")
            T.eq(GetItemUserData(gear), 0, "purchase has no player ownership tag")
            UnitRemoveItem(buyer, gear)
            T.eq(T.pickupGroundItem(ally, gear), true, "ally keeps the dropped item")
            T.eq(GetItemUserData(gear), 0, "pickup has no player ownership tag")
            UnitRemoveItem(ally, gear)
            T.eq(T.pickupGroundItem(buyer, gear), true, "gear can be passed back")
            RemoveItem(gear)
        end
    end)

    T.check("a teammate can use an amulet combined on the packhorse", function()
        for _, id in ipairs({"I00Z", "I001", "prvt", "pmna"}) do T.buyItem(pack, shop, id) end
        local combined = GetItemOfTypeFromUnitBJ(pack, T.id("I012"))
        T.ok(combined, "miRaculix Amulett was created")
        T.eq(GetItemUserData(combined), 0, "crafted gear has no owner")
        UnitRemoveItem(pack, combined)
        T.eq(T.pickupGroundItem(ally, combined), true, "ally receives crafted gear")
        RemoveItem(combined)
    end)

    T.check("packhorse purchases recreated on the ground have no owner", function()
        for _, id in ipairs({"stel", "tkno", "tgxp"}) do
            bj_lastCreatedItem = nil
            T.buyItem(pack, shop, id)
            local gear = bj_lastCreatedItem
            T.eq(GetItemTypeId(gear), T.id(id), "recreated " .. id)
            T.eq(GetItemUserData(gear), 0, "no ownership tag")
            T.eq(T.pickupGroundItem(ally, gear), true, "another player can collect " .. id)
            RemoveItem(gear)
        end
    end)

    T.check("random boots dropped by a full inventory are shareable", function()
        local fills = {}
        for i = 1, 6 do fills[i] = T.buyItem(first, shop, "rat9") end
        local create, boots = CreateItem, nil
        CreateItem = function(id, x, y)
            local it = create(id, x, y)
            if id == T.id("bspd") then boots = it end
            return it
        end
        FF_GiveRandomBoots(first)
        CreateItem = create
        T.ok(boots, "boots dropped")
        T.eq(GetItemUserData(boots), 0, "boots have no owner")
        T.eq(T.pickupGroundItem(ally, boots), true, "ally keeps boots")
        RemoveItem(boots)
        for _, it in ipairs(fills) do RemoveItem(it) end
    end)
end
