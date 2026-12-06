-- The mass starts the AFK countdown in both maps. A responsive player stays.
local afk, late, cpu = 2, 4, 3
if T.map == "solo" then afk, late, cpu = 5, 8, 12 end
local lobby = T.defaultLobby()
lobby[cpu] = { name = "Computer#3", computer = true }
T.lobby(lobby)

-- the "... within N seconds, or you are removed" warnings each player was shown: N per warning
local warned = {}
local display = DisplayTimedTextToPlayer
function DisplayTimedTextToPlayer(p, x, y, d, msg)
    local n = msg and msg:match("within (%d+) seconds, or you are removed")
    if n then
        local s = GetPlayerId(p) + 1
        warned[s] = (warned[s] and warned[s] .. "," or "") .. n
    end
    if display then return display(p, x, y, d, msg) end
end

T.boot()
if T.map == "799x" then
    local M = require("modes")
    T.advance(2)
    M.pick("pro")
    M.untilStarted(12)
    T.advance(5)
else
    T.advance(20)
end
T.pickHero(1)

local waited = 0
while not udg_mass_active and waited < 300 do
    T.advance(1)
    waited = waited + 1
end
T.check("the mass begins (799X: 90 s countdown, Solo: 50 s)", function()
    T.ok(udg_mass_active, "mass active after " .. waited .. " s")
end)

local function rosterSlots()
    local out = {}
    for _, kind in ipairs({ "roster", "roster_more" }) do
        for _, r in ipairs(T.events(kind)) do
            for slot in (r[2] or ""):gmatch("(%d+):") do out[#out + 1] = tonumber(slot) end
        end
    end
    table.sort(out)
    return table.concat(out, ",")
end

local function checkNotKicked(when)
    T.check(when .. ": nobody is removed", function()
        T.eq(#T.events("afk"), 0, "afk records")
        T.eq(T.result(afk), nil, "the map's verdict for the AFK slot")
    end)
end

local function checkKicked()
    T.check("the AFK player is removed by the map's own kick", function()
        T.eq(T.result(afk), "defeat", "the map's verdict for the AFK slot")
        if T.map == "799x" then
            T.eq(udg_leave_or_votekick[afk], true, "the map's leaver handling ran (leave_or_votekick)")
        else
            T.eq(udg_player_active[afk], false, "player_active of the AFK slot")
        end
    end)
    T.check("the computer and the late player stay", function()
        for _, s in ipairs({ 1, late, cpu }) do T.eq(T.result(s), nil, "the map's verdict for slot " .. s) end
        T.eq(udg_player_active[late], true, "player_active of the late player")
    end)
    T.check("the AFK slot doesn't count: an afk record, no roster entry, no stats row", function()
        local ev = T.events("afk")
        T.eq(#ev, 1, "afk records")
        if ev[1] then T.eq(ev[1][3] .. "," .. ev[1][4], afk .. "," .. lobby[afk].name, "afk slot,name") end
        T.eq(T.stats(afk), nil, "stats row of the AFK slot")
        T.ok(not rosterSlots():find("%f[%d]" .. afk .. "%f[%D]"), "roster without the AFK slot: " .. rosterSlots())
        T.ok(T.stats(1) ~= nil, "stats row of slot 1")
    end)
end

if T.map == "solo" then
    T.advance(4)
    T.pickHero(late)
    T.advance(9)
    T.check("one warning 5 s after the mass: 10 s left", function()
        T.eq(warned[afk], "10", "warnings to the AFK slot (seconds left)")
    end)
    checkNotKicked("13 s after the mass")
    T.advance(3)
    checkKicked()
else
    T.eq(udg_autopoool_allowed, true, "pooling already open at mass")
    T.advance(1)
    T.check("the auto hero: the human players without one got a random hero at the mass", function()
        for _, s in ipairs({ afk, late }) do T.ok(udg_herO[s] ~= nil, "a hero for slot " .. s) end
        T.ok(udg_herO[cpu] ~= nil, "the map's auto-pick gives the computer one too")
    end)
    T.advance(5)
    T.chat(late, "back")
    T.advance(7)
    checkNotKicked("13 s after the mass")
    T.eq(warned[afk], "10", "one warning ten seconds before removal")
    T.advance(3)
    checkKicked()
end

T.advance(60)
T.check("a kick later in the game never happens again", function()
    T.eq(#T.events("afk"), 1, "afk records")
end)
