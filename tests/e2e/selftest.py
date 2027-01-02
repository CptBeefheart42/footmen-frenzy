#!/usr/bin/env python3
"""Negative controls for the e2e checks: doctored copies of a real, passing run must FAIL, for the right reason.

    tests/e2e/selftest.py <out dir of a passing ffa run> [<out dir of a passing probe run>]
                          [--skills <799x-skills out dir>] [--kd <799x-kd out dir>]
                          [--trade <799x-trade out dir>] [--settings <799x-settings out dir>]

Each mutation is what a real regression would look like in the files the map writes: the result's end missing, an
engine counter stuck at 0, the file under the wrong name, a slot's second stats row lost, a tie in the placements,
a kill-log row short of a field, a kill log off the -kd counters, a game crash, an Allies-menu trade not counted; for the probe, Blizzard dealing no damage at level 5; for the skills, a spell
that costs no mana; for the settings, a choice that is not saved, a key that casts nothing, a vote asked again. The unmodified copy must pass first, else the selftest proves nothing.
"""
import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.common.checks import Checks  # noqa: E402
from tests.common.paths import E2E_DIR  # noqa: E402
from tests.common.preload import rewrite_rows  # noqa: E402


def result_file(d):
    """The run's result file (ff_result.txt or ff_result_<token>.txt)."""
    return next(Path(d).glob("ff_result*.txt"))


def crashed(d):
    """Leaves the crash note run.py writes when the game crashed (a run that ended still has its END)."""
    (Path(d) / "crash.txt").write_text("after=120s\nlast=END\n")


def drop_gameend(d):
    """Removes the result's gameend row."""
    rewrite_rows(result_file(d), lambda r: None if r.startswith("gameend,") else r)


def zero_dmg_bld(d):
    """Sets slot 1's building damage to 0."""
    rewrite_rows(result_file(d), lambda r: re.sub(r"dmg_bld=\d+", "dmg_bld=0", r) if r.startswith("stats,1,") else r)


def wrong_token(d):
    """Renames the result file to another game's token."""
    result_file(d).rename(Path(d) / "ff_result_123.txt")


def lose_second_stats_row(d):
    """Keeps only slot 3's first stats row."""
    seen = []

    def fn(r):
        if r.startswith("stats,3,"):
            seen.append(r)
            return r if len(seen) == 1 else None
        return r
    rewrite_rows(result_file(d), fn)


def given_by_script(d):
    """Makes slot 2's pooled gold show up as gold received on the score screen."""
    rewrite_rows(result_file(d), lambda r: r.replace(",recv=0,", ",recv=500,", 1) if r.startswith("stats,2,") else r)


def placement_tie(d):
    """Turns place 3 into a second place 2."""
    rewrite_rows(result_file(d), lambda r: r.replace("placement,3,", "placement,2,", 1))


def short_killlog_row(d):
    """Cuts the last field off the kill log's first owner row."""
    done = []

    def fn(r):
        if not done and not r.startswith(("owner,", "herokill,")):
            done.append(r)
            return r.rsplit(",", 1)[0]
        return r
    rewrite_rows(next(Path(d).glob("ff_killlog*.txt")), fn)


def killlog_off_by_one(d):
    """Adds one unit kill to the kill log's first owner row (a log that drifted from the -kd counters)."""
    done = []

    def fn(r):
        if not done and not r.startswith(("owner,", "herokill,")):
            done.append(r)
            name, unit, rest = r.split(",", 2)
            return f"{name},{int(unit) + 1},{rest}"
        return r
    rewrite_rows(next(Path(d).glob("ff_killlog*.txt")), fn)


def trade_not_given(d):
    """Drops the Allies-menu trade from the score screen (what a lost tribute would look like)."""
    rewrite_rows(Path(d) / "ff_e2e.txt",
                 lambda r: re.sub(r",given1=\d+,", ",given1=0,", r) if r.startswith("trade,step=tribute,") else r)


def skills_mana_zero(d):
    """Makes the first effective cast free of mana (what a level with unset cells does)."""
    done = []

    def fn(r):
        if not done and r.startswith("c,") and ",eff=1," in r and ",mana=0," not in r:
            done.append(r)
            return re.sub(r",mana=\d+,", ",mana=0,", r)
        return r
    rewrite_rows(Path(d) / "ff_e2e.txt", fn)


def blizzard_l5_zero(d):
    """Makes Blizzard's level 5 lane lose no hit points (a level that hits nothing)."""
    rewrite_rows(Path(d) / "ff_probe.txt",
                 lambda r: re.sub(r"=\d+", "=0", r) if r.startswith("BZ lane5 L5 lost_14s:") else r)


def without_row(start, text):
    """A mutation that removes the records of a start of the settings scenario that hold `text`."""
    return lambda d: rewrite_rows(Path(d) / start / "ff_e2e.txt", lambda r: None if text in r else r)


def with_row(start, after, row):
    """A mutation that adds a record to a start of the settings scenario after the one that holds `after`."""
    def mutate(d):
        file = Path(d) / start / "ff_e2e.txt"
        rewrite_rows(file, lambda r: f'{r}" )\n\tcall Preload( "{row}' if after in r else r)
    return mutate


def saved_as(start, name, old, new, when="player"):
    """A mutation that changes what a start of the settings scenario left in a player file, or held `when` it was copied."""
    def mutate(d):
        file = Path(d) / start / when / name
        text = file.read_text()
        if old not in text:
            raise ValueError(f"{file} does not hold {old}")
        file.write_text(text.replace(old, new))
    return mutate


def rewritten(start, old, new):
    """A mutation that changes the records of a start of the settings scenario."""
    return lambda d: rewrite_rows(Path(d) / start / "ff_e2e.txt", lambda r: r.replace(old, new))


def opens_at_its_end(d):
    """The long list of "What's new" shows its last lines when it comes up."""
    folder = Path(d) / "new"
    shutil.copy(folder / "news-stable-end.png", folder / "news-stable-top.png")


@dataclass(frozen=True)
class Mutation:
    """A doctored copy of a run and the failure it must cause.

    Attributes:
        name: The regression it stands for, in words.
        mutate: Changes the copied run dir in place.
        expect: Text of the FAIL line the checker must print (empty: any failure).
    """

    name: str
    mutate: object
    expect: str = ""


FFA = [
    Mutation("the result's gameend row missing", drop_gameend, "gameend written once"),
    Mutation("an engine counter stuck at 0 (dmg_bld)", zero_dmg_bld, "stats,1 dmg_bld"),
    Mutation("the result under another token", wrong_token, "result files written"),
    Mutation("a slot's second stats row lost", lose_second_stats_row, "stats,3: every key"),
    Mutation("a tie in the placements", placement_tie, "placements 1..N"),
    Mutation("script gold counted as received on the score screen", given_by_script, "leave the score screen's given"),
    Mutation("a kill-log row one field short", short_killlog_row, "kill log owner rows"),
    Mutation("the game crashed", crashed, "the client did not crash"),
]
PROBE = [Mutation("Blizzard level 5 deals no damage", blizzard_l5_zero)]
SKILLS = [Mutation("one cast free of mana (unset level cells)", skills_mana_zero, "mana spent")]
TRADE = [Mutation("the Allies-menu trade not counted as gold given", trade_not_given, "gave 300")]
SETTINGS = [
    Mutation("a choice that is not saved", saved_as("new", "ff-settings.txt", ";vote.heroes=ap", ""), "holds every choice"),
    Mutation("a skin that is not put on", without_row("new", "skin,wears=2,hero=2,own=0,tries=0"), "the veil is worn"),
    Mutation("a locked skin that can be used", with_row("new", "name=skins", "option,skin.veil=3"), "the wreath is not"),
    Mutation("a hero that still wears the general skins", rewritten("new", "hero=0,own=1", "hero=2,own=1"), "one hero takes its veil off"),
    Mutation("a hero's own skins that are not saved", saved_as("new", "ff-skins.txt", ";H005=0", ""), "holds the hero's own skins"),
    Mutation("a table that does not scroll", without_row("again", "table,skip="), "the wheel scrolls"),
    Mutation("a zoom that is lost", saved_as("new", "ff-config.txt", "|K1", "K1"), "ff-config.txt holds the zoom"),
    Mutation("the unknown option of a later version lost", saved_as("again", "ff-settings.txt", ";later.option=7", ""),
             "leaves only what this version does not know"),
    Mutation("a mistake in the layout file", lambda d: (Path(d) / "new" / "layout-errors.txt").write_text("(x.fdf//1) Error\n"),
             "new: the game read the map's layout files"),
    Mutation("the quest log opening with F9", with_row("new", "name=window", "quests,open=1"), "quest log never opened"),
    Mutation("a grey page that opens", with_row("new", "name=window", "page,label=Library"), "open nothing"),
    Mutation("an option that changes by itself", with_row("new", "name=pages", "option,pool.keep=50"), "changes by itself"),
    Mutation("the zoom lost when the match starts", rewritten("new", "camera=2600", "camera=1650"), "zoom of the saved file"),
    Mutation("an older version's save that drops a later option", saved_as("again", "ff-settings.txt", ";later.option=7", "", "changed"),
             "keeps the option of a later version"),
    Mutation("an automatic camera that can't be stopped", rewritten("observer", "camera,mode=0", "camera,mode=2"), "the window stops it"),
    Mutation("a bot that counts itself", lambda d: rewrite_rows(next(Path(d).glob("observer/ff_menu_*.txt")),
                                                                 lambda r: r.replace("people,0,0", "people,0,1")),
             "does not count itself"),
    Mutation("an observer who stays although they chose to leave", rewritten("observer", "playing,after=1", "playing,after=3"), "out by themselves"),
    Mutation("the second start crashed", lambda d: crashed(Path(d) / "again"), "again: no crash"),
]
# what only a map with two lists of news can get wrong: a version that follows a stable release directly has one
TWO_LISTS = [Mutation("a list of news that opens at its end", opens_at_its_end, "news-stable: the wheel shows")]
# what only a map with the page "Hotkeys" can get wrong, and only one without it
OWN_KEYS = [
    Mutation("a key that casts nothing", without_row("new", "spell,id=A0KE"), "cast each skill"),
    Mutation("an item key that uses nothing", without_row("new", "item,id=pghe"), "use each item"),
    Mutation("an item that hits nobody", without_row("new", "aimed,at=enemy"), "hits the clicked enemy"),
    Mutation("a skill cast by typing in the chat", with_row("new", "name=chat", "spell,id=AHds"), "in the chat do nothing"),
    Mutation("a skill cast by choosing its key", with_row("new", "name=keys", "spell,id=AHds"), "choosing a key uses no skill"),
    Mutation("a selection lost by choosing keys", rewritten("new", "kept,hero=1,troop=0", "kept,hero=0,troop=0"), "selected again after it"),
    Mutation("troops deselected by an item", rewritten("new", "kept,hero=1,troop=1", "kept,hero=1,troop=0"), "still selected after aiming"),
]
NO_OWN_KEYS = [
    Mutation("a saved key that casts although keys are off", with_row("new", "name=no keys", "spell,id=AHds"), "use no skill and no item"),
    Mutation("a saved key that casts at the next start", with_row("again", "name=saved keys", "spell,id=AHds"), "a saved key casts"),
    Mutation("the grey page \"Hotkeys\" opening", with_row("new", "name=window", "page,label=Hotkeys"), "open nothing"),
    Mutation("F4 taking the selection", lambda d: rewrite_rows(Path(d) / "new" / "ff_e2e.txt",
                                                               lambda r: re.sub(r"(selected,.*summons=)0", r"\g<1>2", r)), "F4 selects no summons"),
    Mutation("the saved keys lost from the file", saved_as("new", "ff-config.txt", "K1081087069", "K1000000000"), "the ten hero keys"),
]
KD = [Mutation("a kill log one kill off the map's counters", killlog_off_by_one, "kill log owner rows = the map's counters")]


def run_check(cmd):
    """Runs a checker.

    Args:
        cmd: The command line.

    Returns:
        (exit code, the FAIL lines it printed).
    """
    p = subprocess.run(cmd, capture_output=True, text=True)
    return p.returncode, [line for line in p.stdout.splitlines() if line.startswith("FAIL")]


def control(checks, label, run_dir, cmd, mutations, prepare=None):
    """Checks the unmodified run, then every mutation of a copy of it.

    Args:
        checks: Where the outcomes are recorded.
        label: The run's kind (`ffa`, `probe`, `skills`), for the check names.
        run_dir: The real run.
        cmd: Builds the checker's command line for a run dir.
        mutations: The doctored variants.
        prepare: Called on the copy before every check (to add files the checker needs), or None.
    """
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp) / "run"
        shutil.copytree(run_dir, d)
        if prepare:
            prepare(d)
        code, fails = run_check(cmd(d))
    checks.check(f"the unmodified {label} run passes", code == 0, "; ".join(fails[:3]))
    for m in mutations:
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp) / "run"
            shutil.copytree(run_dir, d)
            if prepare:
                prepare(d)
            m.mutate(d)
            code, fails = run_check(cmd(d))
            want = f" -> FAIL '{m.expect}'" if m.expect else " -> FAIL"
            checks.check(f"{label}: {m.name}{want}", code != 0 and any(m.expect in f for f in fails),
                         f"exit {code}, fails {fails[:4]}")


def main(argv=None):
    """Runs the negative controls.

    Args:
        argv: The command line (default: sys.argv[1:]).

    Returns:
        The exit code: 1 when a control failed, else 0.
    """
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("ffa", type=Path, help="out dir of a passing ffa run")
    ap.add_argument("probe", type=Path, nargs="?", help="out dir of a passing probe run")
    ap.add_argument("--skills", type=Path, help="out dir of a passing 799x-skills run")
    ap.add_argument("--kd", type=Path, help="out dir of a passing 799x-kd run")
    ap.add_argument("--trade", type=Path, help="out dir of a passing 799x-trade run")
    ap.add_argument("--settings", type=Path, help="out dir of a passing 799x-settings run")
    a = ap.parse_args(argv)
    py, checker = sys.executable, str(E2E_DIR / "check_e2e.py")
    checks = Checks("selftest")
    control(checks, "ffa", a.ffa, lambda d: [py, checker, "ffa", str(d)], FFA)
    if a.probe:
        control(checks, "probe", a.probe, lambda d: [py, str(E2E_DIR / "check_probe.py"), str(d / "ff_probe.txt")],
                PROBE)
    if a.skills:
        expect = a.skills.parent / "stage" / "799x-skills" / "skills_expect.json"
        control(checks, "skills", a.skills, lambda d: [py, checker, "skills", str(d), "--map", "799x"], SKILLS,
                prepare=lambda d: shutil.copy2(expect, d / "skills_expect.json"))
    if a.kd:
        control(checks, "kd", a.kd, lambda d: [py, checker, "kd", str(d)], KD)
    if a.trade:
        control(checks, "trade", a.trade, lambda d: [py, checker, "trade", str(d)], TRADE)
    if a.settings:
        scope = (a.settings / "new" / "ff_e2e.txt").read_text()
        control(checks, "settings", a.settings, lambda d: [py, checker, "settings", str(d)],
                SETTINGS + (OWN_KEYS if "scope,hotkeys=1" in scope else NO_OWN_KEYS) + ([] if "news=1" in scope else TWO_LISTS))
    return checks.report()


if __name__ == "__main__":
    sys.exit(main())
