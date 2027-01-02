"""The verdict on the e2e scenario "settings": the Settings window and the players' files on the real client.

The scenario starts the map three times (tests/e2e/addons/settings/starts.json); each start leaves its own folder with
the addon's records, the screenshots and the player's files (`player/`) as the game left them.
"""
import re
import subprocess
from pathlib import Path

from tests.common.preload import read_rows
from tests.e2e.client import ui_point

# what the player chooses in the first start; every option of the map is here (tests/test_settings_menu.py)
CHOSEN = {
    "camera.observer": "auto", "pool.keep": "150", "pool.menu": "on", "vote.pool": "allow", "vote.heroes": "ap",
    "endscreen.show": "off",
    "skin.veil": "2", "skin.others": "off",
    "key.clear": "L", "key.pool": "B", "key.summons": "Alt-N",
    "hero.skill1": "G", "hero.skill2": "E", "hero.skill3": "R", "hero.skill4": "T",
    "hero.item1": "W", "hero.item2": "Q", "hero.item3": "D", "hero.item4": "F", "hero.item5": "J", "hero.item6": "K",
}
# what ff-skins.txt holds then: one hero without a veil
OWN_SKINS = "FFK1;H005=0"
INFO_PAGES = ("Commands", "What's new", "Credits")
GREY_PAGES = ("Library",)
# the pages of the Skins window as the counting names them
SKIN_PAGES = ("page.skins", "page.skins_heroes", "page.skins_help")
# the skills the player's keys cast, in order: the Paladin's first one with Shift and without, his other one, then those
# with a key of their own in the game
CASTS = ("AHds", "AHds", "AHhb", "A0KE", "A044", "A00P", "A006", "A0OE", "A0B6", "A0M2")
# what the keys of the first three items use: one without a target, one on the clicked enemy, the town portal home
ITEMS = ("pghe", "wneg", "I004", "stwp")
# what the player's file holds before the first start (tests/data/player-files/after-7.10.0)
OLD_ZOOM, OLD_KEYS = "2600", "081087069000000000000000101337"
SAVED_TEXT = re.compile(r'BlzSetAbilityTooltip\(\d+, "-([^"]*)", \d+\)')


def saved(folder, name, when="player"):
    """What a player file holds after the start, or as the runner copied it `when` the scenario asked: the text the map
    saved, or "" without the file."""
    path = Path(folder) / when / name
    return "".join(SAVED_TEXT.findall(path.read_text())) if path.is_file() else ""


def open_pages(own_keys):
    """The pages a click opens; "Hotkeys" only while the map lets players choose keys."""
    return ("Game", "End screen", *(("Hotkeys",) if own_keys else ()), *INFO_PAGES)


def page_key(label):
    """The name the counting has for a page: "What's new" is `page.whats_new`."""
    return "page." + label.lower().replace("'", "").replace(" ", "_")


def is_key(name):
    """Whether an option of CHOSEN is a key."""
    return name.startswith(("key.", "hero."))


def options(text):
    """The options in the text of ff-settings.txt as a dict; {} when it does not start with the format's mark."""
    mark, *rows = text.split(";")
    return dict(row.split("=", 1) for row in rows) if mark == "FFS1" else {}


class Stages:
    """A start's records, cut into the stages of the scenario.

    Attributes:
        run: The start's records (check_e2e.Run).
        rows: Stage name to its records, in order; a stage played several times has all of them.
        own_keys: Whether this map has the page "Hotkeys".
    """

    def __init__(self, run):
        self.run, self.rows, name = run, {"start": []}, "start"
        self.own_keys = run.one("scope").get("hotkeys") == "1"
        for row in run.e2e:
            if row.startswith("stage,"):
                name = re.search(r"name=([^,]+)", row).group(1)
            self.rows.setdefault(name, []).append(row)

    def of(self, stage, kind):
        """The records of a kind in a stage, without the kind."""
        return [row.split(",", 1)[1] for row in self.rows.get(stage, []) if row.startswith(kind + ",")]

    def pages(self, stage):
        """The pages that came up in a stage; "-" is the closed window."""
        return [row.removeprefix("label=") for row in self.of(stage, "page")]

    def changes(self, stage):
        """The options that got a new value in a stage, as [(name, value)]."""
        return [tuple(row.split("=", 1)) for row in self.of(stage, "option")]


def check_every_start(run, name, start):
    """What holds in each start: it was played to the end, and the game's quest log never came up."""
    # the observer's match ends on the client before the map can say so
    run.check(f"{name}: played to the end", start.e2e and start.e2e[-1].split(",")[0] == ("playing" if name == "observer" else "END"),
              f"last record {start.e2e[-1:]}")
    run.check(f"{name}: no crash", not (start.out / "crash.txt").exists(), "crash.txt")
    layout = start.out / "layout-errors.txt"
    run.check(f"{name}: the game read the map's layout files without a mistake", not layout.exists(),
              layout.read_text().splitlines()[0] if layout.exists() else "")
    run.eq(f"{name}: the game's quest log never opened", start.rec("quests"), [])
    times = [int(s["t"]) for s in start.rec("stage")]
    run.check(f"{name}: the game went on while the window was open", times == sorted(set(times)), str(times))


def check_window(run, stages):
    """The windows open and close by button, key, Esc and Close; what is not ready does nothing."""
    run.eq("button twice, F9 three times, Esc; Skins by its button and F8; the button and Close; grey pages open nothing",
           stages.pages("window"), ["Game", "-"] * 3 + ["General", "-"] + ["Game", "-"])
    run.eq("no option changes by itself", stages.changes("window") + stages.changes("pages"), [])
    run.eq("every page comes up on a click", stages.pages("pages"),
           ["Game", "End screen", *(["Hotkeys"] if stages.own_keys else []), "Commands", "Credits", "What's new", "Game", "-"])


def check_options(run, stages):
    """Every option of the pages "Game" and "End screen" changes by mouse, and nothing else does."""
    clicked = ("camera.observer", "pool.menu", "pool.keep", "vote.pool", "vote.heroes", "endscreen.show")
    run.eq("pages Game and End screen: each click changes its one option", stages.changes("options"),
           [(name, CHOSEN[name]) for name in clicked])
    run.eq("pages Game and End screen: all their options were tried", sorted(clicked),
           sorted(name for name in CHOSEN if not is_key(name) and not name.startswith("skin.")))


def check_keys(run, stages):
    """Every key option takes a new key, and only the option."""
    changes = stages.changes("keys")
    run.eq("a key has one job: the second skill takes X from the first", changes[:3],
           [("hero.skill1", "X"), ("hero.skill1", "none"), ("hero.skill2", "X")])
    run.eq("Backspace gives the standard back, Esc changes nothing", changes[3:5],
           [("hero.skill2", "none"), ("hero.skill1", "G")])
    run.eq("choosing a key uses no skill and no item", stages.of("keys", "spell") + stages.of("keys", "item"), [])
    run.eq("the hero is selected again after it", stages.of("cast", "kept"), ["hero=1,troop=0"])
    run.eq("every key option has its new key", dict(changes), {k: v for k, v in CHOSEN.items() if is_key(k)})


def check_skins(run, stages):
    """The Skins window: a skin of the player's own is worn by everybody's eyes and saved, a locked one only tried on; a
    hero with its own skins does not wear the general ones."""
    run.eq("the Skins window opens by its button, turns to its help and closes", stages.pages("skins"), ["General", "How it works", "-"])
    run.eq("the veil is worn; the locked wreath can't be used, only tried on", stages.of("skins", "skin"),
           [f"wears=2,hero=2,own=0,tries={tries}" for tries in (0, 4, 0)])
    run.eq("the choice and hiding the others' skins are saved, the wreath is not", stages.changes("skins"),
           [("skin.veil", CHOSEN["skin.veil"]), ("skin.others", CHOSEN["skin.others"])])
    run.eq("the window opens where it was left, and turns to the heroes", stages.pages("hero skins"), ["How it works", "Custom heroes", "-"])
    run.eq("one hero takes its veil off, gets the general one back by its reset, and takes it off again",
           stages.of("hero skins", "skin"),
           ["wears=2,hero=0,own=1,tries=0", "wears=2,hero=2,own=0,tries=0", "wears=2,hero=0,own=1,tries=0"])
    run.eq("the general choice stays as it is", stages.changes("hero skins"), [])


def check_table(run, stages):
    """The table of heroes with more of them than fit."""
    rows = stages.of("table", "table")
    run.check("the wheel scrolls to the last row, a row at a time", rows[:2] == ["skip=1", "skip=2"], str(rows))
    run.eq("the bar scrolls back to the first", rows[-1:], ["skip=0"])


def check_zoom(run, stages, again):
    """The zoom of the old file counts from the start, and the window's slider moves the camera."""
    def read(row):
        return dict(part.split("=") for part in row.split(","))
    before = read((stages.of("start", "zoom") or ["is=0"])[0])
    before["page"] = read((stages.of("pages", "zoom") or ["page=0"])[0]).get("page")  # the page's slider follows when it opens
    run.eq("zoom of the saved file: map, camera and both sliders", before,
           dict.fromkeys(("is", "camera", "beside", "page"), OLD_ZOOM))
    after = read((again.of("start", "zoom") or ["is=0"])[0])
    after.pop("page", None)  # the window's slider follows when the page opens
    run.check("the slider in the window moved the zoom, and it was there at the next start",
              int(after["is"]) >= int(OLD_ZOOM) + 200 and len(set(after.values())) == 1, str(after))


def check_use(run, stages):
    """The player's own keys work, and only as keys."""
    run.eq("the new keys cast each skill, those with a key of their own in the game too",
           stages.of("cast", "spell"), [f"id={skill}" for skill in CASTS])
    run.eq("the item keys use each item", stages.of("items", "item"), [f"id={item}" for item in ITEMS])
    run.eq("the item with a target hits the clicked enemy, the town portal goes home", stages.of("items", "aimed"),
           ["at=enemy", "at=home"])
    run.eq("the troop selected with the hero is still selected after aiming", stages.of("chat", "kept") or stages.of("items", "kept"),
           ["hero=1,troop=1"])
    quiet = [row for row in stages.rows.get("chat", []) if not row.startswith(("stage,", "chat,", "kept,"))]
    run.eq("the same letters in the chat do nothing", quiet, [])
    chosen = stages.run.one("selected")
    run.eq("the summons key selects the summons, and the clear key cleared the messages",
           [chosen.get("n"), chosen.get("summons"), chosen.get("cleared")], ["2", "2", "1"])
    pooled = stages.run.one("pooled")
    run.check("the pool key asks for a teammate, then sends the gold above 150; F3 does nothing any more",
              pooled.get("to") in ("2", "3") and 850 <= int(pooled.get("sent", 0)) <= 950
              and pooled.get("sent") == pooled.get("got"), str(pooled))


def check_no_keys(run, stages):
    """Without the page "Hotkeys" the keys of the saved file do nothing, and F2 and F3 have their standard jobs."""
    run.eq("the keys of the saved file use no skill and no item", stages.of("no keys", "spell") + stages.of("no keys", "item"), [])
    run.check("they were pressed", "no keys" in stages.rows, str(list(stages.rows)))
    chosen = stages.run.one("selected")
    run.eq("F4 selects no summons, and F2 cleared the messages", [chosen.get("summons"), chosen.get("cleared")], ["0", "1"])
    pooled = stages.run.one("pooled")
    run.check("F3 asks for a teammate, then sends the gold above 150",
              pooled.get("to") in ("2", "3") and 850 <= int(pooled.get("sent", 0)) <= 950
              and pooled.get("sent") == pooled.get("got"), str(pooled))


def check_usage(run, start, own_keys):
    """The anonymous counting saw what this one player did, each thing once."""
    used = {row["name"]: row["n"] for row in start.rec("used")}
    expected = {"zoom", "use.pool", "use.clear", *map(page_key, open_pages(own_keys)), *SKIN_PAGES}
    if own_keys:
        expected |= {"use.skill", "use.item", "use.summons", *(f"key.{name}" for name in CHOSEN if is_key(name))}
    run.eq("usage: everything the player used, and nothing else", sorted(used), sorted(expected))
    run.eq("usage: one person counts once", set(used.values()), {"1"})


def text_box(picture):
    """The pixels of the long text of "What's new" in a screenshot of the client's 1402x824 window, as bytes."""
    left, top = ui_point(1402, 824, 0.30, 0.34)
    right, bottom = ui_point(1402, 824, 0.84, 0.74)
    return subprocess.run(["convert", str(picture), "-crop", f"{right - left}x{bottom - top}+{left}+{top}", "-depth", "8",
                           "gray:-"], capture_output=True, check=True).stdout


def changed(before, after):
    """The share of the text's pixels that differ clearly between two screenshots."""
    first, second = text_box(before), text_box(after)
    return sum(abs(a - b) > 40 for a, b in zip(first, second)) / max(len(first), 1)


def check_news(run, folder, lists):
    """The lists of "What's new", one or two, come to an end: more turns of the wheel change nothing. The long one, all
    changes since the last stable release, scrolls to get there; the newest changes may fit without."""
    for name, scrolls in (("news-newest", False), ("news-stable", True))[:lists]:
        top, end, still = (folder / f"{name}-{part}.png" for part in ("top", "end", "still"))
        taken = all(p.is_file() for p in (top, end, still))
        run.check(f"{name}: screenshots", taken, str(folder))
        if taken:
            moved, after = changed(top, end), changed(end, still)
            run.check(f"{name}: the wheel shows the text to its end", after < 0.002 and (moved > 0.01 or not scrolls),
                      f"{moved:.1%} changed, then {after:.1%}")


def check_new(run, stages, folder):
    """The first start: a player whose ff-config.txt holds a zoom and hero keys."""
    vote = stages.run.one("vote")
    run.eq("without a saved vote the questions come up, and the clicks count", [vote.get("pool"), vote.get("heroes")],
           ["2", "2"])
    run.eq("without the option the pool menu stays away: nobody was chosen",
           [row for row in stages.rows.get("options", []) if row.startswith("menu")], [])
    check_window(run, stages)
    check_options(run, stages)
    check_skins(run, stages)
    if stages.own_keys:
        check_keys(run, stages)
        check_use(run, stages)
    else:
        check_no_keys(run, stages)
    check_usage(run, stages.run, stages.own_keys)
    check_news(run, folder, int(stages.run.one("scope").get("news", 2)))
    shared = {k: v for k, v in CHOSEN.items() if not k.startswith("hero.") and (stages.own_keys or not is_key(k))}
    run.eq("ff-settings.txt holds every choice", options(saved(folder, "ff-settings.txt")), shared)
    run.eq("ff-skins.txt holds the hero's own skins", saved(folder, "ff-skins.txt"), OWN_SKINS)
    keys = "".join(f"{ord(CHOSEN[name]):03d}" for name in CHOSEN if name[:5] == "hero.") if stages.own_keys else OLD_KEYS
    run.check("ff-config.txt holds the zoom and the ten hero keys", re.fullmatch(r"\d{4}\|K1" + keys, saved(folder, "ff-config.txt")),
              saved(folder, "ff-config.txt"))


def check_again(run, stages, folder):
    """The second start: the saved choices count, a broken value falls back to the standard, and an option of a later
    version survives every save."""
    vote = stages.run.one("vote")
    run.eq("the saved votes answered both questions: no dialog waited for a click",
           [vote.get("pool"), vote.get("heroes"), vote.get("step")], ["2", "2", "3"])
    expected = {k: v for k, v in CHOSEN.items() if not k.startswith("hero.") and k not in ("pool.keep", "key.clear")
                and (stages.own_keys or not is_key(k))}
    run.eq("every game knows the saved choices; the broken value is the standard",
           dict(row.split("=", 1) for row in stages.of("start", "shared")), expected)
    run.eq("the saved skins are on from the start", stages.of("start", "skin")[-1:], ["wears=2,hero=0,own=1,tries=0"])
    run.eq("a saved key casts, with the page \"Hotkeys\" only", stages.of("saved keys", "spell"), ["id=AHds"] if stages.own_keys else [])
    menu = stages.run.one("menu")
    run.check("the pool menu opened by itself, and the clicked teammate got the gold",
              menu.get("asked") == "1" and menu.get("to") in ("2", "3") and int(menu.get("sent", 0)) >= 1000
              and menu.get("sent") == menu.get("got"), str(menu))
    run.eq("a changed option", stages.changes("change"), [("pool.keep", "50")])
    first = options(saved(folder, "ff-settings.txt", "changed"))
    run.eq("saving keeps the option of a later version", [first.get("pool.keep"), first.get("later.option")], ["50", "7"])
    run.eq("the reset leaves only what this version does not know, and the skins",
           saved(folder, "ff-settings.txt"), "FFS1;skin.veil=2;skin.others=off;later.option=7")
    run.eq("the reset leaves the heroes' own skins", saved(folder, "ff-skins.txt"), OWN_SKINS)
    run.eq("the reset gives the game's zoom back, and with the page \"Hotkeys\" the keys", saved(folder, "ff-config.txt"),
           "1650|K1" + ("000" * 10 if stages.own_keys else OLD_KEYS))


def check_observer(run, stages, folder):
    """The third start: a bot's client that watches."""
    run.eq("the saved automatic camera is on from the start; the window stops it and starts it again, and then it stays",
           [row["mode"] for row in stages.run.rec("camera")], ["2", "0", "2", "2"])
    free = dict(part.split("=") for part in (stages.of("camera off", "zoom") or ["is=0"])[0].split(","))
    run.eq("the free camera has the saved zoom", [free.get("is"), free.get("camera")], ["4000", "4000"])
    playing = [int(row["after"]) for row in stages.run.rec("playing")]
    run.eq("\"Leave after 10 seconds\": the winners come first", stages.run.one("winners").get("page"), "1")
    run.check("and the observer is out by themselves", playing and 9 <= playing[-1] <= 16, f"last in the match after {playing[-1:]} s")
    run.eq("an observer's window opens and closes", stages.pages("observer"), ["Game", "Commands", "-", "Commands", "-"])
    token = stages.run.one("e2e").get("token")
    run.eq("the bot's client writes the anonymous count, and does not count itself",
           read_rows(folder / f"ff_menu_{token}.txt"), ["format,1", "people,0,0"])
    for start in ("new", "again"):
        run.eq(f"{start}: a player's computer writes no count", list((folder.parent / start).glob("ff_menu*")), [])


def check_settings(run, make_run):
    """Judges the three starts.

    Args:
        run: The scenario's run, which takes the verdicts.
        make_run: Reads the records of a start's folder (check_e2e.Run).
    """
    starts = {name: make_run(run.out / name) for name in ("new", "again", "observer")}
    stages = {name: Stages(start) for name, start in starts.items()}
    for name, start in starts.items():
        check_every_start(run, name, start)
    check_new(run, stages["new"], starts["new"].out)
    check_zoom(run, stages["new"], stages["again"])
    check_again(run, stages["again"], starts["again"].out)
    check_table(run, stages["again"])
    check_observer(run, stages["observer"], starts["observer"].out)
