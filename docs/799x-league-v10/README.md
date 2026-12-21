# 799X League v10 playtest

This is an optional playtest of one complete League map. The patch targets the original 799X source at `8c04031bfc592395e7d2a8a7af4ae88de56b9c2a`. It includes the changes together so the earlier individual PRs can stay closed. Checking out this review branch leaves both default maps unchanged.

## Build one map

From the review branch in a clone with the normal FF build dependencies and release store configured, run the following in a fresh worktree. Use a new worktree path if this one exists. Fetch main first if your clone lacks the pinned commit.

```sh
git worktree add --detach ../league-v10-playtest 8c04031bfc592395e7d2a8a7af4ae88de56b9c2a
git -C ../league-v10-playtest apply --whitespace=nowarn - < docs/799x-league-v10/league-v10.patch
cd ../league-v10-playtest
python tools/ff build 799x --name "799X League v10.w3x"
```

The result is `build/799x/799X League v10.w3x`. Use the project's normal setup in that worktree if tools or blobs are missing. Do not apply the patch directly over a newer branch. It was tested against the pinned base. The separate worktree keeps later upstream work intact.

## What to check in a lobby

1. Have one teammate leave with 1,001 gold. Check the remaining humans' balances, the leaver balance and any computer share. Try Collect before and after pooling opens and then destroy the base. The sum should be conserved. With two eligible humans, Collect leaves one gold in the base and final destruction pays the remainder. Verify No-Pool separately.
2. Capture the hill, try to attack it as holder, ally and opponent, then let it return to neutral. Verify the old team stops receiving income and an allied recapture preserves the hold timer.
3. Repick in All Random and try a stale Single Draft offer. If no alternative exists the player should keep their hero.
4. Check Lawyer's level 4–6 factories, Scout's 20-second cooldown, Holy Dog Aura's 4-second normal duration and Jaina's 575 top hit with no extra level 5–6 damage over time. Check the shop arrows and zoom.
5. Compare the troop intervals in spawn.csv. The last two columns refer to the scripted cooldowns. Check the faster Archer, Banshee and Crypt Fiend waves, Berserker regeneration, Burning Archer mana, both Abomination variants and armor types.
6. Review Cat's Drunken Haze, Akama's Shadow Veil, Witch Doctor's wards, Ravage's separate Roots, Zeus, Shere-Khan, Firelord, Soviet Sniper and Decoy Bomb impact. Guardian is enabled. Stats and the hotkey editor are disabled for this playtest.

## Evidence and limits

The League script passed pjass and 142 targeted simulation checks across 36 cases. The hill fixture declares the inherited Gold Mine structure type. The object round trip matched all 14 files. A rebuild from the patch matched the installed map's object files and string table byte for byte and its JASS after normalizing line endings. No live client validation. The reported complete disappearance of a large balance during a normal departure remains unconfirmed. The earlier forced no-recipient case does not establish that a real departure produces that state.
