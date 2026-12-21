# Pick changes for 7.10.0-rc3

Use this page to bring selected gameplay changes into [CPT’s RC3](https://github.com/CptBeefheart42/footmen-frenzy/tree/ac35108408f6caac3e60523e1ec7aad1890ab25f). For the original playtest, [download v13](https://github.com/NorthStarEnergy/footmen-frenzy-contributions/releases/download/799x-league-v13-playtest/799X.League.v13.w3x) or [rebuild it from its own base](README.md). Both routes stay in the same PR.

**For release review, start with leaver gold, hill income, repicks and stale draft offers.** You can take those fixes while keeping RC3’s balance, unit production and wave voting.

## Try a selection

From a clone where `origin` points to CptBeefheart42/footmen-frenzy, create a clean worktree. Choose an unused directory. The second fetch retrieves this PR and the restore copies only the review folder into that worktree.

```sh
git fetch origin tag 7.10.0-rc3
git worktree add --detach ../rc3-picks 7.10.0-rc3
cd ../rc3-picks
git fetch origin refs/pull/88/head
git restore --source=FETCH_HEAD --worktree -- docs/799x-league-v13
python docs/799x-league-v13/choose.py --list
python docs/799x-league-v13/choose.py gold-leavers hill-income fix-repick fix-draft
```

The last command checks the selected source files without writing. Edit the names as desired, then apply **one selection per fresh worktree**. The selector checks the original files, combines nearby edits against their RC3 line numbers, includes dependencies once and refreshes the hotkey inventory when object data changes. It does not commit or install anything.

```sh
python docs/799x-league-v13/choose.py gold-leavers hill-income fix-repick fix-draft --apply
git diff --stat -- projects/799x
python tools/ff build 799x --name "RC3 picks.w3x"
```

Use the normal RC3 setup and release blobs for the build. The output is `build/799x/RC3 picks.w3x`. To keep the edits on a branch, create one in the worktree and stage only `projects/799x`. To try a different combination, start again from clean RC3. The selector intentionally stops on edited input. For a newer build, review and port the selected diffs so that later upstream fixes survive.

Other example selections, each run from clean RC3

```sh
python docs/799x-league-v13/choose.py hero-witch-doctor hero-cat --apply
python docs/799x-league-v13/choose.py hero-zeus spell-chain-lightning --apply
python docs/799x-league-v13/choose.py rate-archer rate-huntress unit-berserker --apply
python docs/799x-league-v13/choose.py --all --apply
```

Every name below links to an ordinary Git patch. For one standalone pick you can also use `git apply --check docs/799x-league-v13/rc3/hero-cat.patch`, then `git apply docs/799x-league-v13/rc3/hero-cat.patch`. Run `python tools/ff hotkeys 799x` after manual object edits. Use [choose.py](choose.py) for multiple picks because several patches add spells at the same location. [rc3.json](rc3.json) records dependencies and clean input hashes.

## Dependencies and scope

- **Leaver gold and hill income** each use `gold-recipients`. Selecting either one adds that helper automatically. It checks human players, active slots and living bases and measures actual gold credited. Either feature can be used alone.
- **Each rate** includes `spawn-clock` automatically. The clock starts with RC3 intervals. Selecting one rate changes that troop on both production paths. Other troop rates stay at RC3. The clock uses the original troop’s attacks and upgrades for switches while keeping each slot’s own bounty. It replaces the legacy periodic timers and handles mass bonuses. Leave it out to keep the RC3 timers.
- **All other picks are independent.** Spell definitions, summons, unit data and required scripts travel together within a hero pick. Chain Lightning is shared between Zeus and Far Seer. Decoy Bomb belongs to Ratling Gunner even though its trigger is named Soviet Sniper. Neither optional spell is pulled in by a hero pick.
- **Two source bases.** `--all` builds the selection on RC3, retaining its base archive, assets, native Footman `hfoo`, lobby systems and tooling. The League rebuild uses a different pinned source and `h060`. Keep the original full patch separate. Do not stack it with these picks. Archived assets, dormant experiments and unrelated differences between the two source trees stay out of the RC3 patches.

## Fixes, economy and modes

| Pick | Effect |
| --- | --- |
| [`gold-leavers`](rc3/gold-leavers.patch) | Respect the pooling lock and No-Pool for collection and splits. Keep remainders, pay final gold once on destruction and stop stale reminders and cleanup scans. |
| [`gold-recipients`](rc3/gold-recipients.patch) | Shared recipient and payment helpers. No payouts change on their own. |
| [`hill-income`](rc3/hill-income.patch) | Stop neutral income, guard empty teams, preserve same-team hold time, block allied attacks and schedule later hills at 15/30/45 minutes. A 9-gold payout split two ways intentionally gives 5 each. |
| [`fix-repick`](rc3/fix-repick.patch) | Draw a legal different hero before consuming an All Random repick. Preserve the current hero when the pool is exhausted. |
| [`fix-draft`](rc3/fix-draft.patch) | Reject a stale offer for a hero already taken outside the team, preserving mirror mode. |
| [`fix-colossal-armor`](rc3/fix-colossal-armor.patch) | Write Naga Summoner armor to the colossal table, leaving switched Dryad armor alone. |
| [`xp-catchup`](rc3/xp-catchup.patch) | Double XP for trailing heroes after the first level 4. End the bonus at each follower’s own level 4. |
| [`race-costs`](rc3/race-costs.patch) | Set switches to 200 / 250 / 300 / 500 / 1,000 across five races. RC3 already has the last two prices. Leave normal upgrades at 800 / 1,500 / 2,500 / 4,000 / 13,500. |
| [`pro-start`](rc3/pro-start.patch) | Make 100 starting gold explicit in competitive play. Preserve RC3’s 230-second pool setting and handle a configured zero delay. |
| [`colossal-vote`](rc3/colossal-vote.patch) | Cap Public at 10. Offer 0 / 1 / 2 / 3 / 4 / 5 / 10 in the second mode. Ties default to 10. Zero turns waves off. |
| [`mode-labels`](rc3/mode-labels.patch) | Label the second and third menu choices Private and Tournament. |
| [`tavern-random`](rc3/tavern-random.patch) | Remove the duplicate Public Random Hero offer from the last All Pick tavern. |
| [`item-ring`](rc3/item-ring.patch) | Ring of J33Bus costs 40,000. |
| [`item-ice-claws`](rc3/item-ice-claws.patch) | Frosty’s Ice Claws use a dedicated 50% life steal ability. |
| [`credits`](rc3/credits.patch) | Include miRaculix in the in-game map author credits. |

## Heroes and shared spells

| Pick | Effect |
| --- | --- |
| [`hero-alchemist`](rc3/hero-alchemist.patch) | Read the transforming hero’s level directly for Chemical Rage. Restore the flat RC3 bounty with both dice fields zero. |
| [`hero-cat`](rc3/hero-cat.patch) | The Craziest Cat Ever gets Drunken Haze. Slow and miss chance scale from 10% to 60%. |
| [`hero-dino`](rc3/hero-dino.patch) | Dino Din gets a dedicated stun and damage spell, `Ad5f`. |
| [`hero-falcon`](rc3/hero-falcon.patch) | Separate the reinforcement spell and its bear summons. |
| [`hero-firelord`](rc3/hero-firelord.patch) | 17 STR / 21 AGI / 16 INT. Volcano range 1,300 / 1,400 / 1,500. |
| [`hero-guard`](rc3/hero-guard.patch) | The Guard gets a separate damage and armor reduction spell. Guardian remains disabled. |
| [`hero-jaina`](rc3/hero-jaina.patch) | Breath of Frost range 500 / 525 / 550 / 575 / 600 / 650. Keep 575 top damage. |
| [`hero-keeper`](rc3/hero-keeper.patch) | Separate Force of Nature and treants. |
| [`hero-lawyer`](rc3/hero-lawyer.patch) | Correct the factory summon progression and rank-three interval. |
| [`hero-mans-best-friend`](rc3/hero-mans-best-friend.patch) | Holy Dog Aura lasts four seconds at ranks five and six. |
| [`hero-priestess`](rc3/hero-priestess.patch) | Priestess of the Moon Scout cooldown 20 seconds at ranks five and six. Adjust owl attack timing and ranges. |
| [`hero-ratling-gunner`](rc3/hero-ratling-gunner.patch) | Dedicated speed buff and Cannon Ball Rain. Add `spell-decoy-bomb` for landing damage. |
| [`hero-ravage`](rc3/hero-ravage.patch) | Give Ravage a dedicated Roots spell at RC3 balance. Keeper stays independent. |
| [`hero-shere-khan`](rc3/hero-shere-khan.patch) | 19 STR / 19 AGI / 16 INT. Adjust critical multiplier, evasion and mana costs. |
| [`hero-soviet-sniper`](rc3/hero-soviet-sniper.patch) | Separate reveal and armor reduction. Ultimate cooldown 300 seconds and mana 200 / 225 / 250. |
| [`hero-summoner`](rc3/hero-summoner.patch) | The Summoner gets a dedicated spell and six Quilbeast definitions. |
| [`hero-sylvanus`](rc3/hero-sylvanus.patch) | Clear Dark Binding building damage and slow at ranks five and six. |
| [`hero-witch-doctor`](rc3/hero-witch-doctor.patch) | Restore the ward kit with separate attack, sentry and healing wards, keeping Transmute. |
| [`hero-zeus`](rc3/hero-zeus.patch) | Set storm damage to 50 / 75 / 85 per wave. |
| [`spell-chain-lightning`](rc3/spell-chain-lightning.patch) | Zeus and Far Seer share `AOcl`. Damage 115 / 155 / 220 / 275 / 350 / 580, six targets at rank one. |
| [`spell-decoy-bomb`](rc3/spell-decoy-bomb.patch) | Deal 25 / 50 / 75 / 100 / 125 / 150 damage on landing within 250. Include tooltip and impact script. Keep the separate stun helper at zero. |

## Troop combat

| Pick | Effect |
| --- | --- |
| [`unit-abominations`](rc3/unit-abominations.patch) | Cannibalize on both normal and Dark Abominations. |
| [`unit-banshee`](rc3/unit-banshee.patch) | Medium armor and one magic attack. |
| [`unit-berserker`](rc3/unit-berserker.patch) | 1.15-second cooldown on both paths and an extra 0.5 HP/s with regeneration. |
| [`unit-burning-archer`](rc3/unit-burning-archer.patch) | 150 starting and maximum mana, 1 mana/s. |
| [`unit-crypt-fiend`](rc3/unit-crypt-fiend.patch) | Movement 340, projectile 1,100. |
| [`unit-militia`](rc3/unit-militia.patch) | Medium armor, one normal attack, 950 HP, 3 armor and 1.1-second cooldown. |
| [`unit-talon`](rc3/unit-talon.patch) | Druid of the Talon projectile 1,800, damage point and backswing 0.15. |
| [`unit-wraith`](rc3/unit-wraith.patch) | Medium armor, one magic attack, projectile 1,800 and backswing 0.15. |

## Production

[All 51 slots and cooldowns](spawn.csv) include the League Footman ID for comparison. Faster waves increase potential gold and XP per minute. The per-kill tables stay at RC3 values.

| Pick | Troop | Slots | RC3 seconds | Selected seconds |
| --- | --- | --- | --- | --- |
| [`spawn-clock`](rc3/spawn-clock.patch) | Scheduler and switch parity | All | RC3 | RC3 until rates are selected |
| [`rate-abomination`](rc3/rate-abomination.patch) | Abomination | 7, 37 | 8 | 7.50 |
| [`rate-archer`](rc3/rate-archer.patch) | Archer | 3, 31 | 8 | 6.50 |
| [`rate-banshee`](rc3/rate-banshee.patch) | Banshee | 9, 39 | 8 | 6.50 |
| [`rate-crypt-fiend`](rc3/rate-crypt-fiend.patch) | Crypt Fiend | 13, 36 | 8 | 6.50 |
| [`rate-dark-tauren`](rc3/rate-dark-tauren.patch) | Dark Tauren | 25, 30 | 8.75 | 8.50 |
| [`rate-dryad`](rc3/rate-dryad.patch) | Dryad | 4, 32 | 8 | 7.50 |
| [`rate-headhunter`](rc3/rate-headhunter.patch) | Headhunter | 23, 27 | 8.75 | 7.25 |
| [`rate-huntress`](rc3/rate-huntress.patch) | Huntress | 22, 28 | 8.75 | 7.25 |
| [`rate-knight`](rc3/rate-knight.patch) | Knight | 1, 34 | 8 | 7.50 |
| [`rate-mortar-bombers`](rc3/rate-mortar-bombers.patch) | Mortar Bombers | 11, 41 | 8 | 7.50 |
| [`rate-raider`](rc3/rate-raider.patch) | Raider | 6, 43 | 8 | 7.50 |
| [`rate-rifleman`](rc3/rate-rifleman.patch) | Rifleman | 21, 26 | 8.75 | 7.25 |
| [`rate-tauren`](rc3/rate-tauren.patch) | Tauren | 24, 29 | 8.75 | 8.00 |
| [`rate-warlock`](rc3/rate-warlock.patch) | Warlock | 10, 40 | 8 | 7.50 |

## Already present in RC3

Archer and Huntress timing and projectile speed, flat per-kill rewards, normal tech prices and the 230-second pooling configuration need no separate edit. The 127 reviewed rank-five and rank-six numeric cells across 41 abilities are already zero in RC3, including the Decoy helper. Rank-six Hop minimum distance is also zero. Akama retains Shadow Clone. The Akama rework and Guardian remain deferred.

## Verification

| Check on tagged RC3 | Result |
| --- | --- |
| Unchanged RC3 control | Built and verified |
| Individual Git patches | 59/59 applied cleanly and matched the selector’s source edits byte for byte before dependency expansion and hotkey refresh |
| Individual selections including declared dependencies | 59/59 built and verified, including pjass |
| Four mixed selections | Passed in either selection order for source composition. All four built and verified |
| All selections combined | Build and map verification passed. All 14 packed object files round-tripped identically |
| Combined script | 328 checks passed in 40 simulated scenarios. [Results by scenario](simulation-results.csv) |

The mixed builds paired leaver gold with hill income, Cat and Witch Doctor with Archer timing, Zeus and Chain Lightning with Alchemist, and Berserker with the clock and Huntress timing. The combined tests exercised 51 spawn intervals and opening and late rewards, all 25 switch paths at research levels 0, 1 and 3, selection, pooling, hills and combat. Packed object checks included all 50 building prices, hero kits, combat values and the 127 upper-rank zeros.

The simulations used the League scenarios with RC3’s runner and the updated vote labels. Pooling test players picked heroes before the 230-second wait as required by RC3’s idle removal. Footman XP checks used RC3’s native unit ID. The same-team hill test checked ownership, timer and gold, omitting the League-only DPS counter. No gameplay condition was disabled to retain players.

Only the combined selection went through the 40 scenarios. Other subsets were build-tested as listed. These are script simulations with controlled events. No live Warcraft III match or complete all-map suite was run. Please repeat the [lobby checks](README.md#lobby-checks) before release. A complete balance loss after a natural disconnect remains unconfirmed.
