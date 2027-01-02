-- The files are there, but can't be read while the game starts (another program holds them, a slow disk).
T.putFile("ff-settings.txt", "FFS1;pool.keep=150")
T.putFile("ff-config.txt", "2600|K1081087069000000000000000101337")
T.filesUnreadable()
T.lobby(T.defaultLobby(), 1)
T.boot()
T.advance(5)
T.check("nothing is written over them", function()
    T.eq(T.saved("ff-config.txt"), "2600|K1081087069000000000000000101337", "ff-config.txt")
    T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=150", "ff-settings.txt")
end)

T.filesUnreadable(false)
if FF_CFG_MENU_PAGES_HOTKEYS then
    FF_SH_Set(FF_SO_Find("hero.item1"), "D"); T.advance(2)
    T.check("a key chosen once they can be read keeps the other keys and the zoom", function()
        T.eq(T.saved("ff-config.txt"), "2600|K1081087069000068000000000101337", "ff-config.txt")
    end)
else
    zoom_Set(3000); T.advance(2)
    T.check("a zoom chosen once they can be read keeps the keys", function()
        T.eq(T.saved("ff-config.txt"), "3000|K1081087069000000000000000101337", "ff-config.txt")
    end)
end
FF_SH_Set(FF_SO_Find("pool.menu"), "on"); T.advance(2)
T.check("and an option keeps the other options", function()
    T.eq(T.saved("ff-settings.txt"), "FFS1;pool.keep=150;pool.menu=on", "ff-settings.txt")
    T.eq(udg_pool_threshold[1], 150, "what was read late counts in the game, too")
end)
