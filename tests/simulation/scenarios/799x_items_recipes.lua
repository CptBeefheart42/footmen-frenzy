-- Item recipes (all 19), ITEM_limits (max-1, max-2, hero bans), ITEM_combo_limits, and Pack Horse rules (9v3).
-- req: REQ-ITEM-001 REQ-ITEM-002 REQ-ITEM-003 REQ-ITEM-004
local M = require("modes")
M.boot()
M.pick("pub")
M.untilStarted(30)
T.advance(2)
T.pickHeroes()
T.advance(2)

local function clearInv(u)
    for slot = 0, 5 do
        local it = UnitItemInSlot(u, slot)
        if it then RemoveItem(it) end
    end
end

local function countItem(u, code)
    local id = FourCC(code)
    local n = 0
    for slot = 0, 5 do
        local it = UnitItemInSlot(u, slot)
        if it and GetItemTypeId(it) == id then n = n + 1 end
    end
    return n
end

local function give(u, code)
    local it = CreateItem(FourCC(code), GetUnitX(u), GetUnitY(u))
    UnitAddItem(u, it)
    return it
end

local RECIPES = {
    { name = "miRaculix_Amulett",      ing = { "I00Z", "I001", "prvt", "pmna" }, res = "I012" },
    { name = "Druids_Amulet",          ing = { "I02O", "I001", "rwiz", "rlif" }, res = "I030" },
    { name = "Amulet_of_Clarity",      ing = { "I02X", "I001", "rwiz" },         res = "I02N" },
    { name = "Amulet_of_Vigor",        ing = { "I03Z", "I001", "mcou" },         res = "I03Y" },
    { name = "Guardian_Shield",        ing = { "I02W", "I001", "I00F" },         res = "I031" },
    { name = "Fist_of_the_Titans",     ing = { "I00B", "bgst", "rlif", "ckng" }, res = "I00X" },
    { name = "Natures_Blessing",       ing = { "I02L", "I02J", "I00D" },         res = "I02M" },
    { name = "Ice_Claws",              ing = { "I00K", "I003", "ratf", "I03C" }, res = "I00W" },
    { name = "Holy_Maiden",            ing = { "I00L", "rde3", "rlif", "prvt" }, res = "I00V" },
    { name = "LightSpeed_Shoes",       ing = { "I00M", "belv", "I00E", "tmmt" }, res = "I00U" },
    { name = "Night_Terror",           ing = { "I00Q", "brac", "rde3", "I00D" }, res = "I00T" },
    { name = "Ninja_Cloak",            ing = { "I00P", "pinv", "clsd", "cnob" }, res = "I00R" },
    { name = "Ring_of_Superiority",    ing = { "I00O", "sbch", "ward", "I00C" }, res = "I00A" },
    { name = "Scepter_of_the_Archmage",ing = { "I00N", "rwiz", "ciri", "crys" }, res = "I00Y" },
    { name = "Staff_of_Sanctuary",     ing = { "I00S", "I00F", "brac", "I02J" }, res = "I010" },
    { name = "Demogorgons_Scepter",    ing = { "I01I", "bgst", "desc" },         res = "I01H" },
    { name = "Chaos_Cloak",            ing = { "I01S", "rst1", "clfm" },         res = "I01R" },
    { name = "Amulet_of_the_Wind",     ing = { "cnob", "I04B" },                 res = "I04A" },
    { name = "Forked_Fury",            ing = { "I02U", "I03C", "ratf" },         res = "rat6" },
}

-- Use a non-restricted hero (Paladin H005) so none of the hero-specific item bans interfere with recipes.
local paladin = T.unit(1, "H005")
SetUnitPosition(paladin, 0.0, -256.0)

T.check("all 19 item recipes combine ingredients into the exact result item", function()
    for _, r in ipairs(RECIPES) do
        clearInv(paladin)
        for _, code in ipairs(r.ing) do
            give(paladin, code)
        end
        T.eq(countItem(paladin, r.res), 1, r.name .. " produces " .. r.res)
        for _, code in ipairs(r.ing) do
            T.eq(countItem(paladin, code), 0, r.name .. " consumes " .. code)
        end
    end
    clearInv(paladin)
end)

T.check("partial recipe ingredients do not combine and unrelated items are preserved", function()
    -- Hold 2 of 3 ingredients for Amulet of Clarity (I02X, I001, rwiz -> I02N) plus an unrelated item (ches).
    clearInv(paladin)
    give(paladin, "I02X")
    give(paladin, "I001")
    give(paladin, "ches")
    T.eq(countItem(paladin, "I02N"), 0, "partial recipe does not produce result")
    T.eq(countItem(paladin, "I02X"), 1, "partial ingredient 1 kept")
    T.eq(countItem(paladin, "I001"), 1, "partial ingredient 2 kept")
    T.eq(countItem(paladin, "ches"), 1, "unrelated item kept before craft")
    -- Adding the final ingredient completes the craft while keeping the unrelated item.
    give(paladin, "rwiz")
    T.eq(countItem(paladin, "I02N"), 1, "completing recipe produces I02N")
    T.eq(countItem(paladin, "ches"), 1, "unrelated item preserved after craft")
    clearInv(paladin)
end)

T.check("ITEM_limits enforces max-1 and max-2 item caps", function()
    local max1 = { "rat9", "stwa", "mcou", "I02J", "rwiz", "ofro", "I042", "ratf", "ckng",
                   "I03C", "belv", "tmmt", "rde3", "bgst", "cnob", "ciri", "rlif", "nspi" }
    for _, code in ipairs(max1) do
        clearInv(paladin)
        give(paladin, code)
        T.eq(countItem(paladin, code), 1, code .. ": 1st kept")
        give(paladin, code)
        T.eq(countItem(paladin, code), 1, code .. ": 2nd dropped")
    end

    for _, code in ipairs({ "I006", "I009" }) do
        clearInv(paladin)
        give(paladin, code)
        give(paladin, code)
        T.eq(countItem(paladin, code), 2, code .. ": 2 kept")
        give(paladin, code)
        T.eq(countItem(paladin, code), 2, code .. ": 3rd dropped")
    end
    clearInv(paladin)
end)

T.check("ITEM_limits drops banned items on restricted heroes while allowing Paladin", function()
    local bans = {
        -- Escape Dagger (desc)
        { hero = "H01I", item = "desc", label = "desc banned on H01I" },
        { hero = "E005", item = "desc", label = "desc banned on E005" },
        { hero = "E007", item = "desc", label = "desc banned on Edge (E007)" },
        { hero = "H02G", item = "desc", label = "desc banned on H02G" },
        { hero = "E00U", item = "desc", label = "desc banned on E00U" },
        { hero = "N01L", item = "desc", label = "desc banned on N01L" },
        { hero = "E00Z", item = "desc", label = "desc banned on E00Z" },
        -- Demogorgon's Scepter (I01H)
        { hero = "H01I", item = "I01H", label = "I01H banned on H01I" },
        { hero = "E005", item = "I01H", label = "I01H banned on E005" },
        { hero = "E007", item = "I01H", label = "I01H banned on Edge (E007)" },
        { hero = "H02G", item = "I01H", label = "I01H banned on H02G" },
        { hero = "E00U", item = "I01H", label = "I01H banned on E00U" },
        { hero = "N01L", item = "I01H", label = "I01H banned on N01L" },
        { hero = "E00Z", item = "I01H", label = "I01H banned on E00Z" },
        -- Critical Katana (rat9), Tusk of Pitlord (stwa), Necklace (nspi)
        { hero = "O003", item = "rat9", label = "Critical Katana banned on Blademaster" },
        { hero = "O003", item = "stwa", label = "Tusk banned on Blademaster" },
        { hero = "O00X", item = "stwa", label = "Tusk banned on Shere-Khan" },
        { hero = "O003", item = "nspi", label = "Necklace banned on Blademaster" },
        -- Talisman of Evasion (evtl)
        { hero = "O00X", item = "evtl", label = "evtl banned on O00X" },
        { hero = "O003", item = "evtl", label = "evtl banned on O003" },
        { hero = "E00F", item = "evtl", label = "evtl banned on Demon Hunter (E00F)" },
        { hero = "N00C", item = "evtl", label = "evtl banned on N00C" },
        { hero = "N00I", item = "evtl", label = "evtl banned on N00I" },
        -- Amulet of the Wind (I04A)
        { hero = "O00X", item = "I04A", label = "I04A banned on Shere-Khan (O00X)" },
        { hero = "O003", item = "I04A", label = "I04A banned on O003" },
        { hero = "E00A", item = "I04A", label = "I04A banned on E00A" },
        { hero = "E00U", item = "I04A", label = "I04A banned on E00U" },
        { hero = "E00O", item = "I04A", label = "I04A banned on E00O" },
        { hero = "H036", item = "I04A", label = "I04A banned on H036" },
        -- Tome of Retraining (tret)
        { hero = "H02I", item = "tret", label = "tret banned on H02I" },
        { hero = "N00Z", item = "tret", label = "tret banned on N00Z" },
        { hero = "H01H", item = "tret", label = "tret banned on H01H" },
        { hero = "H00A", item = "tret", label = "tret banned on Mountain King (H00A)" },
        -- Mask of Death (modt)
        { hero = "H02D", item = "modt", label = "Mask of Death banned on Ranger (H02D)" },
    }
    for _, b in ipairs(bans) do
        local h = T.unit(1, b.hero)
        SetUnitPosition(h, 0.0, -256.0)
        give(h, b.item)
        T.eq(countItem(h, b.item), 0, b.label)
        RemoveUnit(h)
    end
    -- Control: Paladin keeps Escape Dagger, Demogorgon's Scepter, Talisman of Evasion, Amulet of the Wind, Mask of Death.
    for _, code in ipairs({ "desc", "I01H", "evtl", "I04A", "modt" }) do
        clearInv(paladin)
        give(paladin, code)
        T.eq(countItem(paladin, code), 1, "Paladin keeps " .. code)
    end
    clearInv(paladin)
end)

T.check("ITEM_combo_limits enforces pairwise mutual exclusion of rag1, hval, evtl", function()
    local pairs_list = {
        { "rag1", "hval" }, { "rag1", "evtl" },
        { "hval", "rag1" }, { "hval", "evtl" },
        { "evtl", "rag1" }, { "evtl", "hval" },
    }
    for _, p in ipairs(pairs_list) do
        clearInv(paladin)
        give(paladin, p[1])
        T.eq(countItem(paladin, p[1]), 1, "keeps first item " .. p[1])
        give(paladin, p[2])
        T.eq(countItem(paladin, p[1]), 1, "retains " .. p[1] .. " when picking " .. p[2])
        T.eq(countItem(paladin, p[2]), 0, "drops conflicting " .. p[2] .. " when holding " .. p[1])
    end
    clearInv(paladin)
end)

T.check("Pack Horse buying restricted items (stel, tgxp) drops them to ground instead of carrying", function()
    local horse = T.unit(1, "hrdh")
    local shop = T.unit(25, "n007")
    SetUnitPosition(horse, 0.0, -256.0)
    SetUnitPosition(shop, 50.0, -256.0)
    for _, code in ipairs({ "stel", "tgxp" }) do
        T.buyItem(horse, shop, code)
        T.eq(countItem(horse, code), 0, "Pack Horse does not keep bought " .. code)
    end
    RemoveUnit(horse)
    RemoveUnit(shop)
end)

RemoveUnit(paladin)
