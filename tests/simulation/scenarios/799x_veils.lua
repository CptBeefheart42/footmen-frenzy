-- How veils are drawn (projects/799x/addons/52e-skins-veils.j): a player's heroes and their illusions wear the veil chosen
-- for that hero, nobody else's do; a new hero gets it, and a changed shape gets it in its new place. In debug mode, so that
-- every style can be worn.
local M = require("modes")
M.boot()
M.startPub(false, "AR")
T.advance(3)
T.chat(1, "-debug"); T.advance(0.5)

local VEIL, RING = "ffholyveil", "ffhaloring"
local function style(slot, n) T.sync(slot, "ffset", "skin.veil=" .. n); T.advance(0.5) end
local function own(slot, code, n) T.sync(slot, "ffskin", code .. "=" .. (n or "")); T.advance(0.5) end
local hero = udg_herO[1]

T.check("nobody wears a veil without a style", function()
    for slot = 1, 12 do
        if udg_herO[slot] then T.eq(#T.worn(udg_herO[slot], "war3mapImported\\ff"), 0, "slot " .. slot) end
    end
end)

style(1, 2)
T.check("the hero wears its owner's style at its place; others do not", function()
    local veil = T.worn(hero, VEIL)
    T.eq(#veil, 1, "one veil")
    T.ok(veil[1].point == "head" or veil[1].point == "overhead", "on the head")
    T.ok(veil[1].path:match("^war3mapImported\\ffholyveil%d+%.mdx$"), veil[1].path)
    T.eq(#T.worn(T.unit(4, "H005"), VEIL), 0, "slot 4's hero")
end)

T.check("an illusion wears it in the moment it appears", function()
    T.eq(#T.worn(T.summonIllusion(1, "H005", hero), VEIL), 1, "own illusion")
    T.eq(#T.worn(T.summonIllusion(4, "H005", T.unit(4, "H005")), VEIL), 0, "another player's illusion")
end)

T.check("a footman wears none", function()
    local foot = T.unit(1, "hfoo")
    T.advance(1)
    T.eq(#T.worn(foot), 0)
end)

T.check("a hero that changes its shape wears one veil, at the new shape's place", function()
    local u = T.unit(1, "E00F")
    T.advance(1)
    T.eq(T.worn(u, VEIL)[1].point, "head", "the hero's own head")
    u.typeId = T.id("E009")
    T.advance(1)
    local veil = T.worn(u, VEIL)
    T.eq(#veil, 1, "one veil")
    T.eq(veil[1].point, "head alternate", "the demon's head")
end)

T.check("a hero with its own skins keeps them in every shape, and so does its illusion", function()
    local demon, other = T.unit(1, "E00F"), T.unit(1, "H008")
    own(1, "E00F", 3)
    T.eq(#T.worn(demon, "fflaurel") * 10 + #T.worn(other, VEIL), 11, "the demon hunter its own, the archmage the general one")
    demon.typeId = T.id("E001"); T.advance(0.5)
    T.eq(#T.worn(demon, "fflaurel"), 1, "as a demon")
    T.eq(#T.worn(T.summonIllusion(1, "E001", demon), "fflaurel"), 1, "its illusion")
    own(1, "E00F", 0)
    T.eq(#T.worn(demon), 0, "its own nothing")
    own(1, "E00F")
    T.eq(#T.worn(demon, VEIL), 1, "the general one again")
end)

T.check("another style takes the first one's place, and 0 takes it off", function()
    style(1, 1)
    T.eq(#T.worn(hero, VEIL), 0, "no veil")
    T.eq(#T.worn(hero, RING), 1, "the ring")
    style(1, 0)
    T.eq(#T.worn(hero), 0, "nothing")
    style(1, FF_VL_styles + 1)
    T.eq(#T.worn(hero), 0, "an unknown style is nothing")
end)

T.check("every style of the list can be worn", function()
    T.ok(FF_VL_styles >= 3, "styles")
    for n = 1, FF_VL_styles do
        style(1, n)
        T.eq(#T.worn(hero, FF_VL_file[n]), 1, FF_VL_file[n])
    end
end)

T.check("a hero that is gone takes its veil with it", function()
    local u = T.unit(1, "H005")
    T.advance(0.5)
    local before = FF_VL_count
    RemoveUnit(u); T.advance(0.5)
    T.eq(FF_VL_count, before - 1, "veils")
end)
