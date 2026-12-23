# Build plan for the full game

Order of work, with a test for each task. Written 2026-12-23 from `PROJECT.md`. `STATUS.md` on the builder's branch says what is built. All but task 19 have a first version, and 7 of 19 pass. [The third review](../research/ride-review-3.md) says which have passed.

| # | Task | Needs | File |
|---|---|---|---|
| 1 | Hill and path | | [01](01-ride-tasks.md) |
| 2 | Stats from geometry | | 01 |
| 3 | Physics rig | 1, 2 | 01 |
| 4 | Slot effects | 3 | 01 |
| 5 | Controls, crash, relaunch | 3 | 01 |
| 6 | Ride benchmark | 1 to 5 | 01 |
| 7 | Run service: server distance and run states | 5 | [02](02-loop-tasks.md) |
| 8 | Editor and part picker | 2, 3 | 02 |
| 9 | Saving and hybrid slots | 7, 8 | 02 |
| 10 | First session | 5, 8 | 02 |
| 11 | Zones and part unlocks | 6, 7, 9 | 02 |
| 12 | Coins and launch upgrades | 6, 7, 9 | 02 |
| 13 | Playing together | 7 | [03](03-return-and-release-tasks.md) |
| 14 | Daily hill | 1, 7, 9 | 03 |
| 15 | Crash effects, sound and camera | 5 | 03 |
| 16 | HUD and shop screens | 9, 12 | 03 |
| 17 | Analytics | 7 to 12 | 03 |
| 18 | Purchases, switched off | 9, 12, 16 | 03 |
| 19 | Full review and handoff | all | 03 |

## The checkpoint

`PROJECT.md` stops the build after the ride so Ted can judge whether it is fun, and says not to start the economy before that. On the night of 2026-12-22 PT Ted asked for work on "basically all the tasks for the full game". This plan follows the newer request, with three safeguards:

- **All of it stays in LAB.** Ted's "LAB only" has not been lifted, so nothing is moved into MAIN.
- **Coins, unlocks and upgrades sit behind `Config.Features`.** With all of them off, LAB is the bare toy. Ted can judge the ride by itself, which is the test that matters.
- **Nobody marks the game fun, finished or approved except Ted.** Bots can show that it works and is balanced. They can't show that it is fun.

If the ride benchmark misses its aims badly, fix the ride before tasks 11 and 12, because their numbers depend on it.

## The review loop

For each task: build, run its pass check, save the numbers to `research/`, then have someone other than the builder read the code and the numbers. Fix, and rerun only what failed. Stop looping on a task when its pass check holds, or after three tries. After three tries, record what failed and move on.

"Perfected" needs people. After task 19, the next real evidence is Ted on a phone, then the five-person test.

## Steps only Ted can do

Publishing, creating products and passes, setting live prices, server size (scripts can't change it), turning on Studio API access for saving, moving work to MAIN, and phone testing.
