# Ride review, 2026-12-23

**Replaced by [round two](ride-review-2.md).** Its 50% design target and its zone and coin values no longer apply.

Reviewed `physics/toy` at commit `be882f3`: the code by reading it, the 300-ride table by recalculating it. **Nothing was run in Studio for this review.** "Likely" marks what the code suggests but only Studio can prove.

The base is good: one ride function for player and test, hidden parts instead of rebuilding, server-measured distance, and honest notes on what wasn't done. The reported numbers match the raw table.

## Main finding: only the body changes how far you go

`python3 tools/ride_check.py ride-benchmark.csv` compares how much each slot explains with what random grouping explains.

| Slot | Explains | Chance alone | Real effect? |
|---|---|---|---|
| Body | 0.37 | 0.26 | Yes. Light bodies go farther, balls go less far |
| Head | 0.24 | 0.25 | None found |
| Legs | 0.24 | 0.24 | None found |
| Tail | 0.24 | 0.23 | None found |
| Head extra | 0.10 | 0.09 | None found |
| Back extra | 0.13 | 0.10 | None found |

- Middle distance with wings is 3,768 studs. Without any back extra it is 3,766.
- So "no single part dominates" is true mainly because most parts do nothing measurable to distance.
- With about 4 rides per part, small effects could be hidden. The one-part swap test from task 4 is what settles it, and it hasn't been run.
- From the repeat runs, design explains about **29%** of the difference in distance with the clumsy driver and 51% with the good one.

## Fixes, most important first

**1. The main benchmark never pressed the action button.** It ran control A, so no hybrid flapped, hopped or rammed. Yet the game starts on control B, whose only test pressed at fixed times and did worse (2,026 against 2,937). Give the test driver simple sense: flap in the air or before a gap, hop just before a log or rock, ram just before a fence. Then rerun the 300.

**2. Wings are likely measured folded.** The same eagle wings score from 3 to 8 depending on the body, and only dragon wings pass 24. A score of 8 at 100 studs/s lifts about a fifth of the weight. `Stats.box` skips parts at 0.99 transparency or more, so a hidden open wing would be ignored. Check `S.spread` for eagle and bat in Studio, and measure the open wing.

**3. Balance and nose weight are calculated but don't act.** `S.tip` and `S.nose` only choose the crash line. Self-righting has the same strength for every animal apart from its tail.
   - Multiply `upright` by `math.clamp(3.5 / S.tip, 0.5, 1.4)`.
   - Add a forward turning force that grows with `S.nose` above 0.4, only in the air or after a hit.

**4. Nothing on the hill asks for a particular animal.** Eight gaps ended 1 of 300 rides, because the boost strip carries everyone over. Horns smash fences free, but speed alone also breaks them.
   - Every 600 studs or so, put a **three-lane choice** across the whole hill, visible 2 seconds ahead. Examples: a long gap for wings, a fence row for horns, a low log field for long legs, a rough patch for balls or heavy bodies.
   - Every lane can be survived. The wrong one costs speed or one part.
   - Use the boost strip on only some gaps.
   - This replaces luck with a decision, and gives players a reason to change one part.

**5. Everyone goes the same speed.** Eight in ten rides average 93 to 112 studs/s. Let shape set drag, from about 0.7 to 1.4 of today's value using front area, and widen the friction gap between rolling and sliding.

**6. The first landing punishes a quarter of rides.** 94 of 300 are hit near 220 studs, at a strength of 46 to 57 against a limit of 46, mostly while upright. 76 of them read "Too tippy!", which is wrong. Use a limit near 60 for upright landings, and call it a landing.

**7. Rocks end rides in one blow.** 108 of 138 rock endings passed the instant-end strength of 96. Rocks near 2,025 studs alone ended 31 rides. Raise that limit for rocks, or make them glance off, so they cost a part first. Move the 2,025 rock out of the natural line. Keep the hill fixed between runs, because learning it is part of the fun.

**8. Rides go too far for the game around them.** With 1,200-stud zones, 54% of random animals pass three zones on their first ride, and 34 of 300 finish the hill. End the ride on the **2nd** hit instead of the 4th, and let the Toughness upgrade add hits back. In the existing table that gives at most 2,160 studs. Aim for a middle of about **1,500 studs, 15 seconds**.

**9. Tighten the server check.** `Runs` ignores height and sideways position, so flying above or beside the hill counts. Reject more than 150 studs above the ground or past the edge. The fastest measured was 155 studs/s, so 200 is a safer average limit than 250. Recheck both once flapping is tested.

**10. Small things.** `Stats` keeps every design it ever sees, so cap it at a few hundred. A best above zero should also survive rejoin once saving exists.

## Against tasks 1 to 6

| Task | Result |
|---|---|
| 1 Hill | Built. The 9-ball test wasn't run |
| 2 Stats | Built. No list of parts passed or failed |
| 3 Rig | Built. The 30-rig drop test wasn't run |
| 4 Slots | **Fails so far.** The swap test wasn't run, and the table shows no effect for five slots |
| 5 Controls and relaunch | 20 cycles pass on the PC. Touch untested |
| 6 Benchmark | Mostly done. 300 rides are enough, so 400 isn't needed |

| Benchmark aim | Measured | |
|---|---|---|
| None explode | 0 | Pass |
| Under 5% stuck early | 0% | Pass |
| Under 1% at 120 s | 0% | Pass |
| Middle ride 15 to 35 s | 35 s | Just passes |
| Longest 10% at 2 to 5 times the middle | 1.5 times | Miss, cut short by the end of the hill |
| Under 5% finish | 11% | Miss |
| No part in over 25% of the best | 10% | Pass, but see the main finding |
| Steering beats none by 20% | not run | Open |

## What to run after the fixes

1. **Swap test:** 5 base animals, one slot at a time, smallest against largest, 6 runs each with matching random seeds. Aim: at least 15% change in distance, airtime or rotations for every slot.
2. **Design share:** 24 animals, 5 runs. Aim: 50% or more with the clumsy driver, up from 29%.
3. **300 rides**, then `ride_check.py`. Aim: at least four of six slots clearly above chance.
4. **By stretch:** the best 10% on one stretch share under half their members with the best 10% on the next.

## Zones and coins

| Value | Was | Now |
|---|---|---|
| Zone length | 1,200 | **2,400** (1.6 times the middle ride) |
| Hill for three zones | 5,800 | 7,200: about 336 segments, start height 2,500 |
| Coins per stud | 0.10 | **0.03** |
| Price rise per level | 27% | **30%** |

With these, half of model players reach Farm in 2 minutes, Forest in 9, Swamp in 23 and Volcano in 3.6 hours. Speed is measured. **The 1,500-stud middle ride is a target, not a result.** With today's ride and the old zones, half of them would see all ten zones within 6 minutes. After the retune, set zone length to 1.6 times the new measured middle.
