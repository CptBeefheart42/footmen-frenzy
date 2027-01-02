-- Whose veil a hero wears when it changes hands (-swap) and on the winners' hill of the end screen.
local M = require("modes")
local lobby = T.defaultLobby()
lobby[1].name, lobby[2].name = "(EFL)RJE#11113", "ohnoes#11259"
M.boot(lobby)
M.startPub(false, "AR")
for _, slot in ipairs({ 1, 2 }) do T.sync(slot, "ffset", "skin.veil=2") end
T.sync(1, "ffset", "skin.others=off")
T.advance(1)
local VEIL = "ffholyveil"
local a, b = udg_herO[1], udg_herO[2]
local function seen(unit) return #T.worn(unit, VEIL) end

T.check("somebody whose battletag only looks like an owner's gets nothing", function()
    local owns = FF_SK_slot
    for name, want in pairs({ ["RJE#11113"] = true, ["rje#11113"] = true, ["(EFL)RJE#11113"] = true, ["RJE#111"] = false, ["RJE#111130"] = false,
                              ["RJE"] = false, ["#11113"] = false, [""] = false, ["Player 5"] = false }) do
        for skin = 1, FF_SK_count do FF_SK_owns[5 * FF_SK_MAX + skin] = false end
        SetPlayerName(Player(4), name); FF_SK_slot = 5; FF_SK_GiveOwned()
        local any = false
        for skin = 1, FF_SK_count do any = any or FF_SK_owns[5 * FF_SK_MAX + skin] end
        T.eq(any, want, name)
    end
    FF_SK_slot = owns
end)
T.check("slot 1 hides the others' skins and sees the own one", function() T.eq(seen(a), 1, "the own hero"); T.eq(seen(b), 0, "slot 2's") end)
SetUnitOwner(a, Player(1), true); SetUnitOwner(b, Player(0), true)
T.advance(1)
T.check("heroes that change hands are dressed anew for their new owners", function() T.eq(seen(a), 0, "slot 2's now"); T.eq(seen(b), 1, "the own hero now") end)
SetUnitOwner(a, Player(0), true); SetUnitOwner(b, Player(1), true)
T.sync(1, "ffset", "skin.others=on")
T.advance(1)

T.kill(udg_base[4], T.unitsOf(1, T.footman())[1])
T.advance(8)
T.check("the winners wear their veils on the hill", function()
    T.eq(FF_WN_count, 2, "winners")
    for i = 0, FF_WN_count - 1 do T.eq(seen(FF_WN_hero[i]), 1, "slot " .. FF_WN_slot[i]) end
end)
