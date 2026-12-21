# 799X League v13 · Part 1

[Download the playable map](https://github.com/NorthStarEnergy/footmen-frenzy-contributions/releases/download/799x-league-v13-playtest/799X.League.v13.w3x) · [All 51 spawn slots](spawn.csv)

Save the .w3x in your Warcraft III Maps folder, then choose **799X League v13** in Custom Games. This is a test build. It leaves the default maps and live deployment untouched.

The file is 35,068,285 bytes. Its SHA-256 is `b966cc05bd3c1872457cbe678cb5de9dd9ca397f0971f84369b9f0030bd3cbf1`.

## Bring selected changes into CPT’s RC3

[Pick from 59 patches, including 19 individual heroes](PICKS.md). The guide has a fixes-only example, automatic dependency handling and the results of testing against the tagged RC3 source. Use this route for a custom RC3 build.

## Rebuild from the review branch

The patch applies to the pinned 799X source at `8c04031bfc592395e7d2a8a7af4ae88de56b9c2a`. It combines the League changes into a single optional build. Start from this PR branch with the project’s normal build tools and release store available. Fetch the pinned commit if necessary. Use an unused worktree path.

```sh
git worktree add --detach ../league-v13-playtest 8c04031bfc592395e7d2a8a7af4ae88de56b9c2a
git -C ../league-v13-playtest apply --whitespace=nowarn - < docs/799x-league-v13/league-v13.patch
cd ../league-v13-playtest
python -c "from pathlib import Path; p=Path('projects/799x/src/war3map.j'); p.write_bytes(p.read_bytes().replace(b'\r\n',b'\n'))"
python tools/ff build 799x --name "799X League v13.w3x"
```

The Python line normalizes JASS line endings to match the tested input. The output goes to `build/799x/799X League v13.w3x`. Use the normal setup in that worktree if dependencies or blobs are missing. Integrate individual changes carefully with any newer upstream fixes.

## Lobby checks

1. Have a human teammate leave before pooling opens, with 1,001 gold. Try Collect before and after 230 seconds and repeat in No-Pool. Check that the locked base retains its gold. With two eligible humans, an ordinary collection leaves the odd coin on the base. Destroying directly should distribute 500 and 501 once. Repeat with an AI teammate and a destroyed base to check eligibility.
2. Capture the hill. Check ownership, allied attack protection, recapture and the hold timer. On returning to neutral, previous income should cease. Check hill stages 15, 30 and 45 minutes after the first. A 9-gold tick may pay 5 each to two eligible humans.
3. Attempt an All Random repick with no alternate hero and a stale Single Draft offer for a claimed hero. Confirm the original hero and unused repick survive a failed draw.
4. Verify Akama has Shadow Clone, Guardian is unavailable, Witch Doctor has the ward kit, and Stats and the hotkey editor are disabled. Check the Cat’s Drunken Haze, Ravage’s independent Roots and rank-six Hop, Jaina’s top hit, Zeus, Shere-Khan, Firelord and Sniper. Measure Decoy Bomb landing and explosion damage separately at ranks 4–6.
5. Compare the original and switched bases with matching upgrades. Check Archer range, Dryad defense, Banshee and Wraith magic attacks, Militia normal attacks and medium armor. Verify the Naga Summoner does not change Dryad armor. Test the 200/250/300/500/1,000 switch prices and original upgrade prices.
6. Check the [wave intervals](spawn.csv), Berserker regeneration, Burning Archer mana and both Abomination variants. Confirm that per-kill bounties and XP are unchanged. More troops can increase income per minute. Check a trailing hero at level 2 after a leader reaches level 5, then check that double XP ends at the follower’s own level 4.

## Verification

The pinned-source rebuild matched the installed map byte for byte after line-ending normalization. The installed map passed JASS compilation, 14 object round trips and 328 targeted simulation checks across 40 scenarios. These include 25 paired race switches at three research levels. The full all-map suite and a live multiplayer session remain outstanding. A complete loss of the leaver balance in a natural disconnect remains unconfirmed.
