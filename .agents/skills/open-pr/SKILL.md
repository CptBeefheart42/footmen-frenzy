---
name: open-pr
description: Open a pull request for the current branch on GitHub (from the person's fork), after checking the change is one topic, tested and not a duplicate. Always ask before pushing or opening. Use when a change is done and the person wants it reviewed.
---

# Open a pull request

1. **One topic and right base branch.** Choose `--base main` (productive: focused fixes, small agreed tweaks, cleanups)
   or `--base dev` (experimental: new heroes/reworks, new mechanics, broad balance overhauls, mode/pooling changes, or
   changes needing live playtesting — see `AGENTS.md`). Run `git log origin/<base>..HEAD --oneline` and
   `git diff --stat origin/<base>`: if the branch bundles multiple topics, stacks unrelated/competing changes (such as
   mode or pooling rewrites), or commits generated review TSVs / Discord draft dumps under `docs/`, stop and tell the
   person; split or clean it before opening anything.
2. **Not a duplicate, and within the 3-PR limit.** `gh pr list --repo CptBeefheart42/footmen-frenzy --state open --search "<keywords>"`;
   if one exists, say so and ask whether to add to it instead. Also check the contributor's total open PRs (draft or
   ready): `CONTRIBUTING.md` caps open PRs at 3 per contributor and prohibits checked-in `.patch` overlay profiles,
   function-hash release locks, and bulk PR chains. If the limit is reached or the repo is in an `-rc` release freeze
   for `main`, stop and tell the person before opening.
3. **Tested.** `ff check` passes. A new feature or fix has a new or changed test; otherwise the PR says why not.
   Collect short proof of every test run you actually executed — the command and its short summary line (pass/fail/skip
   counts from `ff check`, `ff test sim`, or `ff e2e`), never a full log dump. If a test setup is not available in this
   environment (for example the real-client e2e harness or Warcraft III), note briefly what was not run and why.
4. **Ask before sending.** Show the person the title and body (template: `.github/pull_request_template.md`: what
   changes in the game, the `## Changelog` lines the release notes are made from (pattern in `AGENTS.md`), how it was
   tested including the short test-run proof or unavailable-setup note, whether it was played, which AI tool helped)
   and the branch name. Push and open only after a clear yes: `git push -u origin <branch>` — never push directly to
   `CptBeefheart42/footmen-frenzy` (it is a push mirror that prunes unmirrored branches; contributors push to their fork
   `origin` and maintainers push to the maintainers' forge `origin`, which mirrors the branch to GitHub). Then
   `gh pr create --repo CptBeefheart42/footmen-frenzy --base <main|dev> --draft --fill-first` with that body.
   A practice or unfinished change stays a draft.
5. If `gh` is not logged in, ask the person to run `gh auth login` themselves; never ask for a token in the chat.
6. Tell the person what happens next: a maintainer reads the change, tests it in the project's CI (which runs on the
   maintainers' side, so the checks don't show on GitHub right away), may ask for changes, and merges it; GitHub then
   shows the pull request as merged.
