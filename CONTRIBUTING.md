# Contributing

Everyone is welcome to help improve Footmen Frenzy — bug fixes, balance discussions, tests, tooling, and ideas.
These guidelines keep reviews manageable for the maintainers and make sure contributors don't waste effort on changes
that can't be merged. AI tools follow the same rules (`AGENTS.md` and `.agents/skills/`); new here? Ask your AI tool
for the tour (`/tour` in Claude Code, `$tour` in Codex).

## Before you open a pull request

- **Issue first for non-trivial changes.** For new features, balance changes, tooling, or architectural changes, open a
  GitHub Issue (or align in Discord `#👥dev-discussion`) and get maintainer agreement **before** writing code. Small,
  clear bug fixes can go straight to a pull request. Unsolicited PRs outside an agreed scope may be closed without review.
- **At most 3 open pull requests per contributor** (draft or ready). Wait for review/merge — or close superseded
  drafts — before opening more. Bundle tests with the change they verify instead of opening separate PRs per stat or hero.
- **AI-assisted PRs.** AI coding tools are welcome, but you own the pull request: read your diff, understand every line,
  and test it in-game before opening. Keep PRs small and self-contained; unreviewed AI dumps, bulk PR drops, multi-PR
  dependency chains, and machine-generated integration guides will be closed.
- **Play the ball, not the player.** Critique mechanics, numbers, and diffs — not people. Playtest evidence carries more
  weight than opinion in balance discussions.
- **One canonical map per project.** There is one canonical `799X` map and one `Solo` map. Configurable options belong
  in `project.json` settings (`FF_CFG_*`), never in checked-in `.patch` overlay profiles, parallel build variants, or
  function-hash release locks. Community variants with their own rulesets are always welcome to live in their own forks.
- **Release freeze on `-rc` builds.** Once a release candidate (`-rc1`) is tagged, `main` accepts only critical
  regression fixes for that release. New features, balance proposals, and non-urgent cleanups wait for the next cycle
  (or target `dev`).
- **Scope and release decisions.** Maintainers and community admins have final say on release scope, architecture, and
  timing so releases ship reliably.

## How a change gets into the maps

1. **One idea, one change.** Agree on one thing to change (via an issue for non-trivial work) and how you will see it
   worked in the game. Look at the open pull requests first: if someone is already on it, join that one.
2. **A branch** in your fork of https://github.com/CptBeefheart42/footmen-frenzy (the "Fork" button, once), named after
   the change (`fix/…`, `feat/…`, `balance/…`), starting from:
   - newest `main` for **productive / release-ready** changes (focused bug fixes, small agreed tweaks, cleanups), or
   - newest `dev` for **experimental / playtest-first** changes (new heroes, hero reworks, new mechanics, broad balance
     overhauls, or anything needing live lobby playtesting / new art imports).
3. **Change it** in the text sources: the script (`projects/<map>/src/war3map.j`), the object data
   (`projects/<map>/objects/`), a setting (`projects/<map>/project.json`). Both maps when both have it.
4. **A test** for every new feature and every fix: a simulation scenario, a unit test or an e2e check.
5. **Check and play:** `ff check` passes; `ff install <map>` puts a test map into Warcraft III to try it.
6. **A pull request** from your fork to the matching base branch (`main` for productive changes, `dev` for experimental
   changes) on GitHub, with the template filled in. A practice or unfinished change is a draft.
7. **Review:** a maintainer reads the change, tests it in the project's CI (it runs on the maintainers' side, not on
   GitHub), may ask for changes, and merges it with a merge commit; GitHub then shows the pull request as merged.
   Pull requests to bring into a test game get the `testgame` label.

The project's repository lives on the maintainers' forge; the GitHub repository is its public mirror. Maintainers
bring pull requests in with the `import-pr` skill: read first, checked in an offline sandbox, then tested.

Binary files (models, textures, sounds) never go into git: `ff blobs add` lists them, a maintainer uploads them to the
release store. A map edited in the World Editor (terrain, placement) replaces the map's starting map
(`projects/<map>/base.w3x`, a normal file in git).
