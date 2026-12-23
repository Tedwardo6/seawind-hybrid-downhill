# Build tasks 7 to 12: the loop

LAB only, in the same `HD` folders. Numbers are starting values in `Config`. Agree these module interfaces before building.

| Module | Side | Calls |
|---|---|---|
| `Runs` | server | `begin(player)`, `getDistance(player)`, `finish(player, cause)`, signal `Finished(player, result)` |
| `Profile` | server | `get(player)`, `update(player, fn)`, `isReady(player)` |
| `Unlocks` | server | `owns(player, partId)`, `reachZone(player, zone)` |
| `Wallet` | server | `add(player, amount, reason)`, `spend(player, amount, reason)` returning true or false |
| `Designs` | server | `validate(player, design)`, `save(player, slot, design)`, `load(player, slot)` |

A design is six part ids plus a name. It never stores stats, so ride changes reach every saved hybrid.

## Task 7. Run service

- States: `Editing`, `Ready`, `Riding`, `Ended`. The server owns the state. The client asks to launch, relaunch or edit.
- **The server measures distance itself.** Four times a second it reads the rig's root position, projects it on the path and keeps the farthest point. It never accepts a distance from the client, because the client owns the physics and can send anything.
- Reject NaN and infinite values. Allow an average of at most 250 studs/s over 2 seconds. On a breach, freeze that run's distance and give no reward. Don't kick, since lag can look the same.
- A relaunch opens a new run id. Ignore positions until the rig is within 60 studs of the start.
- **Pass:** 20 normal bot runs with server and client distance within 15 studs. Four cheats fail: teleport to the end, NaN position, two finishes for one run, and 50 relaunches in a second.

## Task 8. Editor

- Reuse the existing `DesignScreen`. Remove its links to digging, fossils and pens. Keep drag and drop.
- Two ways in: **Edit** at the top, and after a crash a **Change something** button that opens the slot blamed for the crash.
- Show three plain labels from the real stats: Weight, Balance, Glide. No numbers.
- Locked parts show as a silhouette with "Reach the Forest".
- **Editing is always free and never uses up a part.**
- **Pass:** from crash to a changed hybrid on the ramp in at most 3 taps. All six slots can be swapped 50 times with no errors and no leftover parts. Every label is readable on a 667 by 375 screen.

## Task 9. Saving and slots

- A slot stores a design. **A crash never removes anything.** Start with 3 slots.
- Evaluate ProfileStore first (handbook chapter 12). Pin the version. Use a data store name made for this game and a separate one in Studio. Check the name is not one from Build a Hybrid, because LAB began as a copy of it.
- If loading fails, the player can still play, sees "Your progress isn't loading", and **nothing is saved** for that visit. Never replace a failed load with a blank profile.
- Save: version, designs, coins, best distance, zones reached, parts, upgrades, daily result, first-session step.
- **Pass:** leave and rejoin keeps everything. A forced load failure writes nothing. Two servers can't both hold one profile. If Studio API access is off, test with a mock and say so in `STATUS.md`.

## Task 10. First session

1. The player joins and a silly ready-made hybrid is already on the ramp: round body, tiny legs, huge head.
2. One big button: **LAUNCH**. Nothing else on screen.
3. The first hill stretch lets this hybrid get about 8 to 15 seconds, then something funny stops it.
4. After the crash: the reason, the distance, and two buttons: **Go again** and **Change something**.
5. After the second run, one new part is given and the editor opens on its slot.

No text walls. Each hint is one short line and closes itself when the player does the step.

- **Pass:** a scripted new player launches within 20 seconds of joining, crashes, swaps a part and launches again within 90 seconds. Rejoining halfway never repeats a finished step or leaves them stuck.

## Task 11. Zones and unlocks

- First playable: Backyard, Farm, Forest, each a third of the 7,000-stud hill (about 2,330). That is 1.6 times the middle ride of a new player with two hits. Later zones are added one at a time.
- **Each zone changes the ground, so different animals do well in it.** Backyard: grass and toys. Farm: bumps and fences that horns break. Forest: logs and gaps that long legs or wings clear. This is what makes a new part worth trying when no part is simply stronger.
- **Forest must be the hardest stretch**, about 3 to 4 hits per 1,000 studs. It measured 1.8, below Farm's 2.0.
- Touching a zone for the first time unlocks its 8 animals, two parts straight away and one more on each later run that reaches it. The unlock shows after the run, never during it.
- **Pass:** rerun the benchmark by zone. The best 10% of designs in one zone should share less than half their members with the best 10% in the next.

## Task 12. Coins and launch upgrades

**Why upgrades are needed.** If no part is stronger than another, a player's distance stops growing. An earlier ten-zone version of our pacing model, using a guessed ride, had about 4 in 10 players never reaching the sixth zone in 20 hours without them.

- Three upgrades that belong to the player and work with **every** hybrid: **Launch power**, **Toughness** (survives more hits), **Repair** (clean riding regrows a part; it replaced Stamina, which added nothing). Twenty levels each. Because they aren't tied to a hybrid, redesigning never costs progress.
- Coins: 0.03 per stud, plus 20% for each zone reached in that run. First visit to a zone pays 100 times its number.
- Every 3 levels of Toughness add one hit. Hits decide distance, so this is the upgrade that matters most.
- Before setting prices, run the bench at levels 0, 10 and 20 of each upgrade. Change or cut any that adds under 10% distance at level 20. Launch power is the likely one.
- First upgrade costs 60. Each level bought, of any kind, raises the price by 30%.
- A failed run still pays for the distance covered.
- [Model](../tools/pacing_sim.py) result for the third version, half of players reach: Farm in 2 minutes, Forest in 9 and the end of the hill in 13. Doubling the hits in Forest makes that 20. See [the third review](../research/ride-review-3.md).
- **Pass:** a bot playing the real economy lands within 30% of the model at Farm, Forest and the end of Forest. No coins from a rejected run. Coins never go below zero under 100 quick purchase requests.
