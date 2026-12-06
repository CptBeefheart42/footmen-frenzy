# Footmen Frenzy balance changes from 799W-RC6

Every **before** value on this page comes from the original **Reforged Footmen Frenzy v7.9.9W-rc6**. Its SHA-256 is `830b60abd5c7cae999b5b562925d7a54c2b5ed96238277f7431eab9660bc409a`. Each current map is compared independently to that file. An unchanged value is identified as such.

[Copy the Discord posts](Discord%20summary.txt) · [Hero notes](Heroes%20-%20Discord.txt) · [Spell ranks](Spells%20-%20Discord.txt) · [Units](Units%20-%20Discord.txt) · [Bounties](Gold%20-%20Discord.txt)

## Tiger Strike

| Rank | 799W-RC6 evasion | Current evasion | Difference |
|---|---:|---:|---:|
| 1 | 10% | 10% | unchanged |
| 2 | 20% | 20% | unchanged |
| 3 | 30% | 25% | −5 percentage points |
| 4 | 40% | 30% | −10 percentage points |
| 5 | 50% | 40% | −10 percentage points |
| 6 | 60% | 50% | −10 percentage points |

The 799X, Solo and local FFA Shared Balance archives already contain this evasion curve. The separate private 799X and Solo League Item Cleanup testers received an evasion-only patch. Their cleanup and critical-strike damage were preserved.

The critical-damage multiplier is a separate comparison. 799W-RC6 uses **2/3/4/5.5/6/6.5×**. Shared Balance uses **2/2.5/3/4/5/6×**. The two League Tiger Strike testers keep the WRC6 multiplier.

## Itemized review

The folders link to tab-separated data read from the final map archives. **Heroes** lists registered roster changes, runtime starting stats and growth, and stored ability lists. **Spells** lists differing numeric per-rank fields. **Troops** lists ordinary production slots and their setup. The downloadable local audit also contains raw object fields, including text and metadata. **Changed functions** is a code index. An inherited or missing value is never treated as zero. Temporary mode modifiers and trigger-written values are separate from editor object fields.

- **799X** · 799X Shared Balance.w3x · [Heroes](wrc6/799x/Heroes.tsv) · [Spells](wrc6/799x/Spell%20rank%20changes.tsv) · [Troops](wrc6/799x/Troop%20setup%20changes.tsv) · [Changed functions](wrc6/799x/Changed%20functions.tsv)
- **Solo** · Solo Foots Shared Balance.w3x · [Heroes](wrc6/solo/Heroes.tsv) · [Spells](wrc6/solo/Spell%20rank%20changes.tsv) · [Troops](wrc6/solo/Troop%20setup%20changes.tsv) · [Changed functions](wrc6/solo/Changed%20functions.tsv)
- **FFA** · FFA Foots Shared Balance.w3x · [Heroes](wrc6/ffa/Heroes.tsv) · [Spells](wrc6/ffa/Spell%20rank%20changes.tsv) · [Troops](wrc6/ffa/Troop%20setup%20changes.tsv) · [Changed functions](wrc6/ffa/Changed%20functions.tsv)
- **League 799X** · 799X League Tiger Strike.w3x · [Heroes](wrc6/league-799x/Heroes.tsv) · [Spells](wrc6/league-799x/Spell%20rank%20changes.tsv) · [Troops](wrc6/league-799x/Troop%20setup%20changes.tsv) · [Changed functions](wrc6/league-799x/Changed%20functions.tsv)
- **League Solo** · Solo Foots League Tiger Strike.w3x · [Heroes](wrc6/league-solo/Heroes.tsv) · [Spells](wrc6/league-solo/Spell%20rank%20changes.tsv) · [Troops](wrc6/league-solo/Troop%20setup%20changes.tsv) · [Changed functions](wrc6/league-solo/Changed%20functions.tsv)

## Review and release

Review [#6](https://github.com/CptBeefheart42/footmen-frenzy/pull/6), then [#13](https://github.com/CptBeefheart42/footmen-frenzy/pull/13), [#14](https://github.com/CptBeefheart42/footmen-frenzy/pull/14), and [#15](https://github.com/CptBeefheart42/footmen-frenzy/pull/15). Use the final stacked version for playtesting. The local test builds are private. No league release has been cut.

Before publishing, run the forge checks on the merged head, test one full Warcraft III lobby on each league map, and verify the deployed bot reads the result. In the client, try all five switches, both race trees, a second hero purchase, both Ghoul attacks, ward ownership, Guardian spells and item transfers. Check gold before and after the Public unlock and after the late bounty trigger.



The earlier full release verification covered the shared-balance stack. The League evasion-only follow-up was checked by reading back the private archives. No live Warcraft III game or deployed-bot test was run for this revision. The repository’s default Linux validation still requires the existing DotNetZip advisory to be resolved.
