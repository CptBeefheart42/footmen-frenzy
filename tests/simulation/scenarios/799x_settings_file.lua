-- The player's own settings (projects/799x/addons/51*-settings-*.j) in the file on their computer.
--   - the file of an older or newer map version, one edited by hand, a damaged one: every value the map knows and
--     allows counts, everything else is its standard value, and names and values the map does not know are kept;
--   - what counts in the game reaches every player's game, and a value nobody may have is refused there too;
--   - a change is saved about a second later, once, and only what differs from the standard is in the file;
--   - the zoom and the hero keys share a file: saving one never loses the other.
local KEYS = FF_CFG_MENU_PAGES_HOTKEYS   -- own keys are on (the variant 799x-hotkeys)
T.putFile("ff-settings.txt", "FFS1;pool.keep=150;pool.menu=maybe;vote.heroes=ap;skin.hero=7;key.clear=Alt-Q;;=;broken;key.summons=F9")
T.putFile("ff-config.txt", "2600|K1081000000000000000000000000000")
T.lobby({ [1] = { name = "Alpha#1111" }, [2] = { name = "Bravo#2222" }, [4] = { name = "Delta#4444" } }, 1)
T.boot()
T.advance(1)

local function mine(name) return FF_SO_mine[FF_SO_Find(name)] end
local function of(slot, name) return FF_SO_Of(slot, FF_SO_Find(name)) end
local function set(name, value) FF_SH_Set(FF_SO_Find(name), value) end

T.check("the values of the file count", function()
    T.eq(mine("pool.keep"), "150", "gold I keep")
    T.eq(mine("vote.heroes"), "ap", "vote on heroes")
    T.eq(mine("key.clear"), KEYS and "Alt-Q" or "F2", "key for the messages")
    T.eq(mine("hero.skill1"), KEYS and "Q" or "none", "first skill, from ff-config.txt")
    T.eq(zoom_Get(), 2600, "zoom, from ff-config.txt")
end)

T.check("a value that is not allowed is the standard value, for that option only", function()
    T.eq(mine("pool.menu"), "off", "pool.menu=maybe")
    T.eq(mine("key.summons"), "F4", "key.summons=F9")
end)

T.check("what counts in the game reached every game", function()
    T.eq(of(1, "pool.keep"), "150", "slot 1's reserve")
    T.eq(udg_pool_threshold[1], 150, "the map's own reserve")
    T.eq(of(2, "pool.keep"), "0", "slot 2 has its own")
    for _, data in ipairs(T.sent("ffset")) do T.ok(not data:find("key.clear", 1, true), "what only this computer needs is not sent: " .. data) end
end)

T.sync(2, "ffset", "pool.keep=500")
T.sync(4, "ffset", "pool.keep=99999")
T.sync(4, "ffset", "key.clear=Q")
T.sync(4, "ffset", "nonsense")
T.advance(1)
T.check("other players' values are checked before they count", function()
    T.eq(udg_pool_threshold[2], 500, "slot 2 chose 500")
    T.eq(udg_pool_threshold[4], 0, "slot 4 sent a value nobody can choose")
    T.eq(of(4, "key.clear"), "F2", "slot 4 sent an option that stays on its computer")
end)

T.check("nothing is written until the player changes something", function()
    T.eq(T.writes("ff-settings.txt"), 0, "ff-settings.txt")
    T.eq(T.writes("ff-config.txt"), 0, "ff-config.txt")
end)

set("pool.keep", "250"); set("pool.keep", "50"); set("pool.menu", "on"); set("pool.keep", "77")
T.advance(0.4)
T.check("the change waits a moment", function() T.eq(T.writes("ff-settings.txt"), 0, "no write yet") end)
T.advance(1.5)
T.check("the file holds what the player changed, and what other map versions wrote", function()
    T.eq(T.writes("ff-settings.txt"), 1, "one write for all changes")
    T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=50;pool.menu=on;vote.heroes=ap;key.clear=Alt-Q;key.summons=F9;skin.hero=7", "the file")
    T.eq(T.writes("ff-config.txt"), 0, "the other file did not change")
    T.eq(udg_pool_threshold[1], 50, "the new reserve counts")
end)

zoom_Set(3100)
T.advance(2)
T.check("a new zoom keeps the hero keys", function()
    T.eq(T.saved("ff-config.txt"), "3100|K1081000000000000000000000000000", "ff-config.txt")
end)
set("hero.item6", "Num5")
T.advance(2)
T.check("a new hero key keeps the zoom; without own keys there is none to save", function()
    T.eq(T.saved("ff-config.txt"), KEYS and "3100|K1081000000000000000000000000101" or "3100|K1081000000000000000000000000000", "ff-config.txt")
end)

T.filesUnreadable()
zoom_Set(1800)
T.advance(2)
set("hero.skill2", "W")
T.advance(2)
T.check("a file that can't be read for a moment loses nothing", function()
    T.eq(T.saved("ff-config.txt"), KEYS and "1800|K1081087000000000000000000000101" or "1800|K1081000000000000000000000000000", "ff-config.txt")
end)
T.filesUnreadable(false)

for page = 1, FF_UI_pages do FF_SM_ResetPage(page) end
T.advance(2)
T.check("reset takes back every option the map knows, and keeps what other map versions wrote", function()
    T.eq(T.saved("ff-settings.txt"), KEYS and "FFS1;skin.hero=7" or "FFS1;key.clear=Alt-Q;key.summons=F9;skin.hero=7", "ff-settings.txt")
    T.eq(T.saved("ff-config.txt"), KEYS and "1650|K1000000000000000000000000000000" or "1650|K1081000000000000000000000000000", "ff-config.txt: the zoom and the hero keys")
    T.eq(udg_pool_threshold[1], 0, "the reserve counts as well")
end)

T.check("every option, each with its longest value, fits into the file and the list", function()
    local size = #"FFS1"
    for i = 1, FF_SO_count do
        local longest = 0
        for value in (FF_SO_values[i] == FF_SO_ANY_KEY and "Alt-Num5" or FF_SO_values[i]):gmatch("[^|]+") do longest = math.max(longest, #value) end
        size = size + #FF_SO_name[i] + longest + 2
    end
    T.ok(size <= 1500, size .. " characters; the file holds 2000, and other map versions need some of them")
    T.ok(FF_SO_count < FF_SO_MAX, FF_SO_count .. " options")
end)
