# Review three: the full loop, 2026-12-23

**The fixes were checked at `1683c8a`. See section 5** for what changed since, including the task count.

Reviewed `physics/toy` at `fc14b5b` (LAB version 35): the code by reading it, the 300-ride table by recalculating it. **Nothing was run in Studio for this review.** "Likely" marks what only Studio can prove.

**Verdict:** the loop is complete enough for Ted to play. Fix the five items in section 2 first, because the first one hides the upgrades from most players.

## 1. How long the hill lasts

**About 13 minutes for a middle player and 9 for a good one.** Both earlier figures were off.

- **The builder's 9 is too low.** Its model spreads ride lengths by 0.70. The 300 measured rides spread by 0.51. That exaggerates lucky long rides. With 0.51 the same model says 15.
- **My 26 is out of date.** It came from the second version. Rides now go farther, because net rescues, free first bumps and healing at gates all came later.
- **The new figure** replays the measured hits along the hill. It reproduces the benchmark: middle 2,520 against 2,592 studs, longest tenth 4,720 against 4,805. Practice and buying habits are still guesses, so read it as 10 to 20 minutes. Run `python3 tools/pacing_sim.py ride-benchmark.csv`.

**Why it is short: Forest is no harder than Farm.** Rides take 1.1 hits per 1,000 studs in Backyard, 2.0 in Farm and 1.8 in Forest. The last stretch should be the hardest.

**Smallest change: make only Forest about twice as hard.** Model, minutes to first reach the end:

| Hits in Forest | Middle player | Good player |
|---|---|---|
| As now | 13 | 9 |
| 1.5 times | 15 | 11 |
| **2 times** | **20** | **13** |
| 2.5 times | 27 | 15 |

Farm and Forest still open after about 2 and 9 minutes, so the start stays quick. The ride doesn't get longer, only the last third gets tenser. It isn't padding if the extra hits come from gates, because gates reward the right animal.

- Put Forest gate rows about 200 studs apart instead of 400. `Path.luau:68` never lets rows be closer than 330, so that limit must change too.
- Closer rows alone may not double the hits, since only a third of Forest hits come from gates. Measure it. `Rig.startCFrame` already accepts a start distance, so 200 rides can begin at 4,700. Aim for 3 to 4 hits per 1,000 studs.
- Don't raise prices or lengthen the hill. Prices barely move the figure, and a full run already takes 70 seconds.

**Reaching the end isn't the end of the game, but the game acts as if it were.** The goal line goes blank after Forest, and finishing pays nothing special. Each ride also gives one part, and there are hundreds. Show "1,200 studs to the finish", then a finish count or best time.

## 2. Fix now

1. **GO AGAIN skips the upgrades.** UPGRADES, DAILY HILL and SHOP show only on the ramp (`Meta.luau:117`). GO AGAIN launches at once. A player who keeps tapping it never sees them, and gets to the ramp only through the editor. Add UPGRADES to the crash screen when one is affordable.
2. **One bad join can stop the server.** If a player leaves during a slow load, `add` still gives them an animal (`Server.server.luau:203`). `SetNetworkOwner` likely errors for someone who has left. The same call sits in the unprotected loop that measures everyone's distance (line 254), so an error there ends coins and unlocks for the whole server. Check `player.Parent` after the wait, and protect each player's turn in the loop.
3. **Parts can be farmed.** Any ride over 100 studs gives a part, usually from the newest zone. Steering off the edge takes a few seconds. Give a newest-zone part only for reaching that zone, and an older one from about 500 studs.
4. **The first-session funnel will lie.** Roblox counts every earlier step as done when a later one is logged ([docs](https://create.roblox.com/docs/production/analytics/funnel-events)). About one new player in three reaches Farm on ride one, which marks "Editor opened" and "Part changed" as done. My plan caused this. End the funnel at step 8 and log Farm and first upgrade as ordinary events.
5. **The daily list can go down.** Scores are written with `SetAsync`. A player whose save didn't load starts from zero and can overwrite their own better score. Use `UpdateAsync` and keep the higher one. A failed write is also never retried.

Smaller:

- **Ram does too much.** It clears fences, logs and rocks. All 30 longest rides have a head extra, against half of all rides. Take logs away from ram and rerun.
- Changes made on the daily hill vanish without a word when you leave it. Say so, or keep them.
- An animal missing from `Animals.list` can be won but never appears in the editor. This is still open from round two, and it breaks "works the day it arrives".
- A new animal shifts which zone the others belong to, because zones are dealt out by position in the list.

**Upgrade results need a better measure.** Gate rows are where rides end: 39 of 300 end at the row near 2,220. The middle distance therefore snaps to a row, and small gains don't show. This may be why Launch and Repair look useless before level 10. Compare averages over paired rides instead.

**Saving:** all six points from round two are fixed in the code, and I found no new way to lose a save. **Coins:** no way to overspend or be paid twice. **Purchases:** off, with no product ids and no buy prompt in the new code. A repeated receipt grants once, and a failed save isn't confirmed.

## 3. The 19 tasks

Judged by each task's own pass check, using what the builder wrote down. **5 passed, 13 partly done, 1 not done.**

| Task | State | What is missing |
|---|---|---|
| 1 Hill | Partly | Ball test from 9 starts |
| 2 Stats | Partly | Printed check of every part, listing failures |
| 3 Rig | Partly | 30-animal drop |
| 4 Slot effects | Partly | Tail has no proven effect. Swap test predates the gate change |
| 5 Controls, crash | **Passed** | Crash-to-ready time isn't written down, but the button is live at once |
| 6 Benchmark | Partly | Steering against none. Longest tenth is 1.8 times the middle, aim 2 |
| 7 Run service | **Passed** | |
| 8 Editor | **Passed** | See the `Animals.list` point above |
| 9 Saving | **Passed** | On a fake store only |
| 10 First session | Partly | Timing: launch in 20 seconds, changed relaunch in 90 |
| 11 Zones | Partly | Test that the best animals differ by zone |
| 12 Coins | Partly | A bot playing the real economy against the model |
| 13 Together | Partly | Data sent per player |
| 14 Daily hill | Partly | 14 days in a row, midnight during a ride |
| 15 Effects, sound | Partly | 50 crashes with no leftovers, stills, roll and slide sounds |
| 16 Screens | Partly | Each button tapped ten times fast |
| 17 Analytics | Partly | Order fails for a good first ride (section 2) |
| 18 Purchases | **Passed** | With fake receipts only |
| 19 Final review | Not done | 20 clean runs on a fresh profile, 10 minutes with two players, handbook checklist |

## 4. Needs Ted to play first

1. **Is it fun**, with the five features off and then on.
2. Controls A or B, on a real phone.
3. Whether a harder Forest feels tense or unfair. The change is easy to undo.
4. What comes after the finish. *My recommendation: a second hill with new obstacles, since the daily hill already builds hills from a seed.* Don't build it before Ted has played.
5. Whether to keep Launch and Repair, or make Toughness less dominant.
6. The roll and slide sounds.

**Order:** section 2, then Forest, then one benchmark, then the missing checks in section 3.

## 5. Check of the fixes, `1683c8a`

Read in the code, not run in Studio. **All five fixes in section 2 are in and right**, as are the ram change, the finish line goal and the daily hill note.

Two small bugs came with them:

1. **The upgrade window shuts after every purchase on the crash screen.** The server's answer calls `setPhase("done")`, and `api.onPhase` closes the window for any phase but the ramp (`Meta.luau:147`). Close it only when the phase really changes.
2. **On a gamepad, the chosen button jumps to Launch power after every purchase**, because `setPhase` calls `focus()`, which picks the first Buy button. Pressing A twice on Toughness buys Toughness, then Launch. Leave the choice alone while it is still a visible button in the open window.

One older bug I missed: **a new player who reaches Farm on ride one never gets its two parts.** The first ride gives nothing by design, but it does mark Farm as reached, so the reward never comes. That is about one new player in three. Give the two parts after ride two, along with the first gift.

Still open from section 2: animals missing from `Animals.list`, and zones that shift when an animal is added.

**Tasks now: 7 passed, 11 partly done, 1 not done.** Zones (11) pass: the best tenth in one zone shares 3, 0 and 2 of 8 animals with the best tenth in another. Analytics (17) pass in Studio, with the dashboard unverified. The 30-animal drop and midnight are done, but tasks 3 and 14 still lack the settling time and the 14 days in a row.

**Pacing:** I reran the model on both new tables and got the builder's figures, 12 and 17 minutes.
