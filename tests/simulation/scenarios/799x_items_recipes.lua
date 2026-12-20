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
        { hero = "E007", item = "desc", label = "Escape Dagger banned on Edge" },
        { hero = "E007", item = "I01H", label = "Demogorgon's Scepter banned on Edge" },
        { hero = "O003", item = "rat9", label = "Critical Katana banned on Blademaster" },
        { hero = "O003", item = "stwa", label = "Tusk banned on Blademaster" },
        { hero = "O003", item = "nspi", label = "Necklace banned on Blademaster" },
        { hero = "E00F", item = "evtl", label = "Talisman of Evasion banned on Demon Hunter" },
        { hero = "H02D", item = "modt", label = "Mask of Death banned on Ranger" },
        { hero = "H00A", item = "tret", label = "Tome of Retraining banned on Mountain King" },
        { hero = "O00X", item = "I04A", label = "Amulet of the Wind banned on Shere-Khan" },
    }
    for _, b in ipairs(bans) do
        local h = T.unit(1, b.hero)
        SetUnitPosition(h, 0.0, -256.0)
        give(h, b.item)
        T.eq(countItem(h, b.item), 0, b.label)
        RemoveUnit(h)
    end
    -- Control: Paladin keeps Escape Dagger and Demogorgon's Scepter.
    clearInv(paladin)
    give(paladin, "desc")
    T.eq(countItem(paladin, "desc"), 1, "Paladin keeps Escape Dagger")
    give(paladin, "I01H")
    T.eq(countItem(paladin, "I01H"), 1, "Paladin keeps Demogorgon's Scepter")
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
