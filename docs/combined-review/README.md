# Combined 799X and Solo review

**Merge on hold.** Main now includes a separate lobby and pooling update. Resolve that conflict with the maintainer before landing this candidate. Keep the authorized gold lock separate from item binding. Also review Dark Dryad slot 33, which pays three more gold than RC6.

**New roster exclusion.** Twisted Fate, Blooddancer, Demon Knight and Veigar are absent from the league maps. Gragas takes Blooddancer’s former slot 51. Zero-availability checks retain the four IDs to block accidental selection. The build removes Blooddancer’s placement from the packaged editor data while preserving the original base archive. Playable builds omit both outdated World Editor trigger files (WCT and WTG). Keep using the source JASS and original base archives for editing. Guardian’s Psionic Recall uses part of the former spell system, including landing damage of 40/70/90/120/140/200. Check Recall, taverns and random selection in both lobbies.

**Hero and summon review** · [799X](799x/Hero%20spells%20and%20summons.txt) · [Solo](solo/Hero%20spells%20and%20summons.txt)

These per-hero lists compare numeric ability and summoned-unit fields, including dedicated spell versions. Missing overrides can inherit stock values. Read the Discord notes for script-controlled values such as Brewer stats, Absinthe and the Queen’s actual Web radius. Phoenix belongs to Edge. No separate Phoenix balance change was found.

This is a private test candidate. The only balance baseline is the original **799W-RC6** archive. [Copy the Discord posts](Discord.txt) or inspect [the filenames and SHA-256 hashes](sources.json). The two maps are compared separately.

| Map | Hero stats and kits | Ability values by rank | Production stats | Script changes |
|---|---|---|---|---|
| 799X | [Heroes](799x/Heroes.tsv) | [Spells](799x/Spell%20rank%20changes.tsv) | [Troops](799x/Troop%20setup%20changes.tsv) | [Functions](799x/Changed%20functions.tsv) |
| Solo | [Heroes](solo/Heroes.tsv) | [Spells](solo/Spell%20rank%20changes.tsv) | [Troops](solo/Troop%20setup%20changes.tsv) | [Functions](solo/Changed%20functions.tsv) |

The tables come from the packed maps. A missing value is distinct from zero. A different ability ID can represent the same spell. Production rows describe normal setup before temporary mode effects. The [item list](../../tests/retired_items.json) and [summon list](../../tests/retired_summons.json) identify the records removed from league source.

## What to merge

Land this branch once through the maintainer forge. It combines [#15](https://github.com/CptBeefheart42/footmen-frenzy/pull/15), [#16](https://github.com/CptBeefheart42/footmen-frenzy/pull/16), [#17](https://github.com/CptBeefheart42/footmen-frenzy/pull/17) and [#10](https://github.com/CptBeefheart42/footmen-frenzy/pull/10). Witch Doctor is already on main. The #15 snapshot contains #13, #14 and #18. Skip #8 and #9. No FFA, Mini Foots, standalone casino or live deployment is included.

The 799X shop conflict was resolved by deleting the retired startup hook and its obsolete XP condition. The Public timer, authorized host gold lock, XP eligibility rules and unbound items are preserved. The build tool drops the unused DotNetZip reference so the dependency audit can run unchanged.

## Before the league test cut

1. Cache the pinned imports with `python tools/cache_overnight_art.py`. Make sure the forge blob store supplies them to CI.
2. Pass `ff pr check` and forge CI against current main. Include the bot parser, Pillow and the pinned wiki stock pack. Run `ff check` on the final source, build both maps and regenerate their wiki bundles.
3. Before release, play a full lobby on each map. Check Public gold before and after 230 seconds, the host override, Pro/Private transfers, hero and packhorse item sharing, Witch Doctor, Guardian, Tiger Swipe, production switches and live summons. Confirm the deployed bot accepts both results.
