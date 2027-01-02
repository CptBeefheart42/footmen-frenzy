"""Runs the simulation scenarios against the maps' transpiled scripts.

Every scenario (tests/simulation/scenarios/*.lua) runs in a fresh Lua state: `799x_*` scenarios on 799X, `solo_*` on
Solo, `799x-pertav_*` on 799X built with per-player taverns on, the rest on both maps; a variant also
plays the scenarios it shares with its map (VARIANTS). Each check prints PASS or FAIL (XFAIL: a known bug of the map, T.knownBug). The files a run
writes in the game's Preload format go to <out>/<map>/<scenario>/ for the contract check against the bot's parser.

    python -m tests.simulation.run <lua dir> <out dir> <lua interpreter> [scenario.lua ...]

<lua dir> holds common.lua, Blizzard.lua and <map>.lua (the runner's `jass-to-lua`; `ff test sim` makes them).
"""
from __future__ import annotations

import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
MAPS = ('799x', 'solo')
# Variants of a map built with some settings changed (tools/ff SIM_VARIANTS): their own scenarios run on them, and those
# of the map whose names start like this.
VARIANTS = {'799x-pertav': (), '799x-nopool': (), '799x-guardian': (), '799x-nomenu': (), '799x-oldend': (), '799x-hotkeys': ('799x_settings_',)}


@dataclass
class Summary:
    """The counts of a simulation run and the scenarios that failed (`<map>/<scenario>`)."""
    passed: int = 0
    failed: int = 0
    known_bugs: int = 0
    broken: list[str] = field(default_factory=list)


def maps_of(scenario: Path) -> tuple[str, ...]:
    """The maps and variants a scenario runs on, from its file name's prefix."""
    sharing = tuple(name for name, shared in VARIANTS.items() if scenario.stem.startswith(shared))
    for name in (*VARIANTS, *MAPS):
        if scenario.stem.startswith(name + '_'):
            return (name, *sharing)
    return MAPS


def _default_jobs() -> int:
    """Worker count from FF_SIM_JOBS or the host's CPU count, at least 1."""
    raw = os.environ.get('FF_SIM_JOBS', '').strip()
    if raw.isdigit() and int(raw) > 0:
        return int(raw)
    return max(1, os.cpu_count() or 1)


def _run_one(lua_dir: Path, out_dir: Path, lua: str, name: str, scenario: Path) -> tuple[list[str], int, int, int, bool]:
    """Runs one scenario on one map and returns (formatted lines, passed, failed, known_bugs, broken)."""
    if not (lua_dir / f'{name}.lua').is_file():
        return ([f'FAIL [{name}] {scenario.stem} :: {lua_dir / name}.lua missing'], 0, 1, 0, True)
    (out_dir / name / scenario.stem).mkdir(parents=True, exist_ok=True)
    result = subprocess.run([lua, str(HERE / 'run.lua'), str(REPO / 'data' / 'common.j'), str(lua_dir), name,
                             str(scenario)], capture_output=True, text=True,
                            env={**os.environ, 'FF_SIM_OUT': str(out_dir)})
    lines, passed, failed, known_bugs = [], 0, 0, 0
    for line in (result.stdout + result.stderr).splitlines():
        for word in ('PASS', 'FAIL', 'XFAIL'):
            if line.startswith(word + ' '):
                line = f'{word} [{name}] {line[len(word) + 1:]}'
                passed += word == 'PASS'
                failed += word == 'FAIL'
                known_bugs += word == 'XFAIL'
                break
        lines.append(line)
    return (lines, passed, failed, known_bugs, result.returncode != 0)


def run(lua_dir: Path, out_dir: Path, lua: str, scenarios: list[Path] | None = None, jobs: int | None = None) -> Summary:
    """Runs scenarios in parallel and prints their checks in deterministic order.

    Args:
        lua_dir: The folder with common.lua, Blizzard.lua and one <map>.lua per map.
        out_dir: Where each run's files go (<out_dir>/<map>/<scenario>/).
        lua: The Lua 5.3 interpreter.
        scenarios: The scenarios to run; all of them when None.
        jobs: Max parallel Lua worker processes; defaults to FF_SIM_JOBS or os.cpu_count().

    Returns:
        The counts and the failed scenarios.
    """
    summary = Summary()
    tasks = [(name, scenario)
             for scenario in (scenarios or sorted((HERE / 'scenarios').glob('*.lua')))
             for name in maps_of(scenario)]
    workers = max(1, jobs if jobs is not None else _default_jobs())
    with ThreadPoolExecutor(max_workers=min(workers, max(1, len(tasks)))) as pool:
        results = list(pool.map(lambda item: _run_one(lua_dir, out_dir, lua, item[0], item[1]), tasks))
    for (name, scenario), (lines, passed, failed, known_bugs, broken) in zip(tasks, results):
        for line in lines:
            print(line)
        summary.passed += passed
        summary.failed += failed
        summary.known_bugs += known_bugs
        if broken:
            summary.broken.append(f'{name}/{scenario.stem}')
    print(f'simulation: {summary.passed} passed, {summary.failed} failed, {summary.known_bugs} known bugs')
    if summary.broken:
        print('simulation: failing scenarios: ' + ' '.join(summary.broken))
    return summary


if __name__ == '__main__':
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    sys.exit(1 if run(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], [Path(p) for p in sys.argv[4:]] or None).broken else 0)
