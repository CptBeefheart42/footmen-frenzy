# Shared balance test

This revision supersedes the earlier Discord numbers for the listed spells and bounties. PR #15 applies the final rules after the hero changes in #14. The local FFA + King tester shares the balance changes and remains a separate map.

## Heroes and units

- **New for Solo and local FFA** — the 799X hero kits, including Witch Doctor and Guardian, and the five two-way production switches. The choices are Ghoul/Burning Archer, Dryad/Mountain Giant, Knight/Marine, Berserker/Grunt, and Warlock/Kodo Beast.
- A production switch locks for 60 seconds. The shared army display has a 60-unit limit. Normal play allows one hero. Drafts, base positions, scoring and other mode-specific rules remain separate.
- The verified native packs have matching combat attributes and loadouts for all 94 registered heroes. Internal spell IDs can differ where a map already uses the same ID for an unrelated spell.
- **Bounties** use the normal 799W RC6 troop table across the bounty-setting triggers. Warlock changes from 50–52 to 43–45. Ghoul gives 37–39 and Grunt gives 38–40. Those units had no production rows of their own in WRC6. Their values use the early Archer and Berserker reference rolls, each reduced by two. Other alternate units use their WRC6 production counterparts.

The packed league maps also agree on all 728 production table entries for the 56 slots. The native testers were checked independently.

## Spell changes

Values run from lowest to highest affected rank. The rows below use the previous 799X/Solo balance for comparison.

| Spell | Field and ranks | Previous | Revised |
|---|---|---|---|
| Chain Lightning | Damage, ranks 4–6 | 275/350/580 | 275/350/580, buff retained |
| Breath of Fire | Damage, six ranks | 85/135/190/250/325/570 | 65/125/170/200/250/550 |
| Breath of Fire | Total damage cap | 1200/1800/2750/3800/5000/8000 | 1000/1600/2500/3400/4500/7500 |
| Breath of Fire | Burn damage per second, ranks 1–3 | 10/20/22 | 7/14/21 |
| Breath of Fire, three-rank variant | Damage | 125/150/200 | 100/125/175 |
| Breath of Frost | Damage | 85/135/200/275/350/575 | 80/125/190/250/325/565 |
| Breath of Frost | Burn damage per second, ranks 5–6 | 21/21 | 0/0 |
| Chaotic Frost | Damage | 80/145/220/280/375/550 | 75/140/210/260/320/510 |
| Monsoon | Damage per wave | 42/62/75 | 45/70/85 |
| Tornado Stomp | Damage | 400/600/800 | 350/550/750 |
| War Stomp (A003) | Damage | 80/100/145/175/225/275 | 80/100/145/175/225/275, verified against 799W |
| Forked Lightning | Damage per target, ranks 1–5 | 110/175/250/300/360 | 90/160/225/290/350 |
| Forked Lightning | Maximum targets | 7/8/9/10/12/15 | 6/6/7/8/8/12 |
| Forked Lightning | Mana cost, ranks 1–3 | 100/100/110 | 120/120/125 |
| Forked Lightning, alternate variant | Damage per target, ranks 1–2 | 100/170 | 90/150 |
| Water Blast | Damage per target, ranks 5–6 | 330/600 | 320/570 |
| Water Blast | Travel distance, ranks 4–5 | 825/850 | 800/800 |

War Stomp variants use their own 799W settings. Deliberate cooldown increases on the other named spells remain. Timed Public gold sharing, open Pro/Private sharing, and unrestricted item transfers are unchanged by this revision.

## Review and release

Review [#6](https://github.com/CptBeefheart42/footmen-frenzy/pull/6), then [#13](https://github.com/CptBeefheart42/footmen-frenzy/pull/13), [#14](https://github.com/CptBeefheart42/footmen-frenzy/pull/14), and [#15](https://github.com/CptBeefheart42/footmen-frenzy/pull/15). Use the final stacked version for playtesting. The local test builds are private. No league release has been cut.

Before publishing, run the forge checks on the merged head, test one full Warcraft III lobby on each league map, and verify the deployed bot reads the result. In the client, try all five switches, both race trees, a second hero purchase, both Ghoul attacks, ward ownership, Guardian spells and item transfers. Check gold before and after the Public unlock and after the late bounty trigger.


## How to review the diff

The gameplay commit contains the updated tables, triggers and tests. The following format-only commit normalizes the object text using the league runner. Packing the object files before and after that commit produced byte-identical files on both maps.

## Test evidence and copy-ready posts

- The packed 799X and Solo league maps agree on the 553 checked spell fields and all 728 production table entries. The private 799X, Solo and FFA maps passed JASS compilation and archive roundtrip checks. Each old map was retained in the test and main archives.
- The gameplay suite passed 344 checks and the result-document suite passed 74. The Linux tooling run passed 148 tests and skipped 6.
- The unmodified Linux release gate stops on NuGet advisory NU1903 for the existing DotNetZip 1.16.0 dependency. Functional validation reports that advisory as a warning in an isolated checkout. The repository's default warning policy is unchanged.
- There was no live Warcraft III playtest or deployed-bot parser run. Keep the league release on hold.
- [Private native authoring source and checksums](https://github.com/NorthStarEnergy/Footmen-Frenzy/tree/c34af1cc5c6ec7ef1c0c9a86d73b2c528d1ee8ca/overnight-authoring/shared-balance)
- [Copy-ready Discord summary](Discord%20summary.txt) · [Heroes](Heroes%20-%20Discord.txt) · [Spells](Spells%20-%20Discord.txt) · [Units](Units%20-%20Discord.txt) · [Gold](Gold%20-%20Discord.txt). Blank lines separate messages. The detailed posts compare the previous private testers to these testers. The earlier overnight changelog remains the record of changes leading up to those predecessors.
