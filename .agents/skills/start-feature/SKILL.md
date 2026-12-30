---
name: start-feature
description: Start a new change to the maps (a fix, a feature, a balance change): agree on one goal and how to tell it worked, check it isn't already being done, and make the work branch. Use whenever someone asks for a change and no branch for it exists yet.
---

# Start a change

1. **Agree on one goal (and check issue-first).** Restate in one plain sentence what will change in the game, and ask
   the person how they will tell it worked when they play the test map (e.g. "Footman costs 120 gold in the shop"). For
   new features, balance changes, tooling, or architectural changes, check that there is an agreed GitHub Issue or
   maintainer sign-off first (`CONTRIBUTING.md`). If the request holds several changes, list them and ask which one
   comes first; the others become later changes.
2. **Check open PRs and the 3-PR limit.** `gh pr list --repo CptBeefheart42/footmen-frenzy --state open` (and
   `--search "<keywords>"`). If an open pull request is about the same thing, tell the person and continue on that
   branch instead (`gh pr checkout <n>`). If the contributor already has 3 open PRs (draft or ready), ask them to finish
   or close superseded drafts before starting another.
3. **Start from the right base branch (`main` vs `dev`).** Pick `origin/main` for productive/release-ready changes
   (focused fixes, small agreed tweaks, cleanups) or `origin/dev` for experimental/playtest-first changes (new heroes,
   hero reworks, new mechanics, broad balance overhauls, mode/pooling changes, or new art imports — see `AGENTS.md`).
   Run `git fetch origin && git switch -c <type>/<short-topic> origin/<main|dev>` with type `fix`, `feat`, `balance`
   or `docs` (e.g. `balance/footman-cost`).
4. **Find where it lives** before editing: the map script (`projects/<map>/src/war3map.j`), object data
   (`projects/<map>/objects/*.txt`), a setting (`project.json`), league code (`league/`) or shared code (`shared/`).
   If it exists in both maps, the change goes into both.
5. **Plan the test** together with the change (AGENTS.md: every feature and fix comes with a test). Then make the
   change, and continue with the `check` and `build-test-map` skills.
