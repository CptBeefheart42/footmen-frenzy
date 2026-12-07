# Combined 799X and Solo review

**Ready for maintainer review against `dev`.** This branch incorporates `fb18cc2`. Dark Dryad production slot 33 now matches 799W-RC6 at **107–117 gold** (105 plus two six-sided dice). Burning Archer base HP is **570 → 550** versus RC6. The production slot and the base unit record both use 550. Both maps check the production values in simulation.

**799X lobby and gold rules**

- A league bot starts Public Single Draft with endless colossals and no menus. Human lobbies choose Public, Pro or Private. Public votes on hero mode, Pro votes on 5 or 10 colossal waves, and Private selects Off or 1–10. An unanswered Private wave picker falls back to Public.
- Public gold unlocks at **3:50** from match start. Pro and Private allow allied transfers immediately. There is no player vote on pooling.
- An authorized hosting bot can send exactly `-nopool` before the Public unlock to disable gold transfers for that match. Watchers, ordinary players and late commands cannot lock gold.
- Heroes and packhorses can share purchases, combined items and ground drops throughout. The live-client test scenarios exercise item sharing before and after the gold override.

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

Review and land [#19](https://github.com/CptBeefheart42/footmen-frenzy/pull/19) once against `dev` through the maintainer forge. The item, summon, wiki and Tiger Swipe patches are already represented. No separate merge of #18 or the older balance branches is needed. FFA remains local. This PR contains no live deployment.

The 799X shop conflict was resolved by deleting the retired startup hook and its obsolete XP condition. The Public timer, authorized host gold lock, XP eligibility rules and unbound items are preserved. The build tool drops the unused DotNetZip reference so the dependency audit can run unchanged.

## Before the league test cut

1. Cache the pinned imports with `python tools/cache_overnight_art.py`. Make sure the forge blob store supplies them to CI.
2. Pass `ff pr check` and forge CI against the current target branch. Include the bot parser, Pillow and the pinned wiki stock pack. Run `ff check` on the final source, build both maps and regenerate their wiki bundles.
3. Before release, play a full lobby on each map. Check Public gold before and after 230 seconds, the host override, Pro/Private transfers, hero and packhorse item sharing, Witch Doctor, Guardian, Tiger Swipe, production switches, live summons and Dark Dryad payouts. Confirm the deployed bot accepts both results.
