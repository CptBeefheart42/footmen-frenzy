-- The files players have from every release (tests/data/player-files/<release>/, in the game's own format): each of
-- them has to give back the same choices for good. A release that adds an option adds a folder; none is ever changed or
-- removed (docs/settings-format.md). While own keys are off, the keys in the files do nothing.
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(3)

local KEYS = { "Q", "W", "E", "none", "none", "none", "none", "none", "Num5", "Alt-Q" }
local function heroKeys(into)
    for i, key in ipairs(KEYS) do into[(i <= 4 and "hero.skill" .. i) or "hero.item" .. (i - 4)] = key end
    return into
end
local RELEASES = {
    { folder = "before-7.10.0", files = { "FFR_Zoom.txt", "FF799X_Hotkeys.pld" }, zoom = "3500", options = heroKeys({}) },
    { folder = "after-7.10.0", files = { "ff-config.txt" }, zoom = "2600", options = heroKeys({}) },
    { folder = "settings-1", files = { "ff-settings.txt", "ff-config.txt" }, zoom = "4000", options = heroKeys({
        ["camera.observer"] = "auto", ["pool.keep"] = "150", ["pool.menu"] = "on", ["vote.pool"] = "allow", ["vote.heroes"] = "ap",
        ["key.clear"] = "Alt-Q", ["key.pool"] = "G", ["key.summons"] = "Num7" }) },
    { folder = "skins-1", files = { "ff-settings.txt", "ff-skins.txt" }, zoom = "", own = { H005 = "2", E00F = "0" }, options = {
        ["camera.observer"] = "auto", ["pool.keep"] = "150", ["pool.menu"] = "on", ["vote.pool"] = "allow", ["vote.heroes"] = "ap",
        ["skin.veil"] = "3", ["skin.others"] = "off", ["key.clear"] = "Alt-Q", ["key.pool"] = "G", ["key.summons"] = "Num7" } },
    { folder = "endscreen-1", files = { "ff-settings.txt" }, zoom = "", options = { ["endscreen.show"] = "off" } },
}
for _, release in ipairs(RELEASES) do
    T.removeFiles()
    for _, name in ipairs(release.files) do T.putRealFile(name, "player-files/" .. release.folder .. "/" .. name) end
    for i = 1, FF_SO_count do FF_SO_mine[i] = FF_SO_standard[i] end
    for hero = 1, FF_SK_heroes do FF_SF_kept[hero] = "" end
    FF_SS_Load(); FF_SS_LoadKeys(); FF_SF_Load()
    T.check("the files of " .. release.folder .. " give back every choice", function()
        for i = 1, FF_SO_count do
            local off = FF_SO_values[i] == FF_SO_ANY_KEY and not FF_CFG_MENU_PAGES_HOTKEYS
            T.eq(FF_SO_mine[i], not off and release.options[FF_SO_name[i]] or FF_SO_standard[i], FF_SO_name[i])
        end
        for name in pairs(release.options) do T.ok(FF_SO_Find(name) > 0, "the map still has the option " .. name) end
        T.eq(FF_ConfigRead(false), release.zoom, "zoom")
        for hero = 1, FF_SK_heroes do T.eq(FF_SF_kept[hero], (release.own or {})[FF_SK_heroCode[hero]] or "", FF_SK_heroCode[hero]) end
    end)
end
