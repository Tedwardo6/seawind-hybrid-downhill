# Ride benchmark, 2026-12-23 (second version, after the ride review)

Every row is one random hybrid riding the real hill in a LAB playtest, on the server, using the same `Ride.step` a player uses.
Raw rows: `ride-benchmark.csv` (300 hybrids, seed 202, hill seed 7, settings as in `src/ReplicatedStorage/HD/Config.luau`).
The first version of this file and table is in commit be882f3.

The **human** test driver decides about three times a second, aims badly, does something random 15% of the time, and presses the action button about two times in three when it would help. It is a guess at a casual player, not measured from people. The start control is B (steer plus one button).

## 300 random hybrids

| | 10% | middle | 90% | longest |
|---|---|---|---|---|
| Distance (studs) | 1,206 | 2,222 | 2,875 | 6,642 |
| Time (seconds) | 12 | 21 | 32 | 62 |

- Average speed 101 studs a second. Nobody reached the end of the 7,000-stud hill. None exploded, none stopped under 150 studs.
- Ended by: log 58, fence 51, brambles 43, tumble 42, gap 37, rock 28, bump 20, legs 7, edge 7, head 5, tree 2.
- Among the 30 longest rides, no part appears more than 4 times (kraken body, bat legs).

## Swapping one part at a time

8 base animals, 6 runs each side, same luck on both sides. Small part against large part (head by weight, legs and tail by length, body by weight), or without against with.

| Slot | Distance | Air time | Rotations |
|---|---|---|---|
| Body | 0% | 0% | -30% |
| Head | +6% | +40% | +70% |
| Legs | +21% | +57% | +24% |
| Tail | +4% | 0% | -19% |
| Horns | +15% | 0% | +3% |
| Wings | +7% | +155% | -2% |
| Shell | +12% | +15% | +7% |

The aim was at least 15% in distance, air time or rotations. Every slot reaches it, the shell only just. This ran before the last change to the long gaps (below).

## Does the design decide how far you go?

- 24 animals, 5 runs each: the design explains **34%** of the distance, up from about 29%. The aim was 50%, so this is **not met**: luck and steering still decide more than the animal.
- `tools/ride_check.py` on the 300 rides: only legs stand clearly above chance (p = 0.02), back extras are close (p = 0.09), the other four do not. The aim was four of six, so this is **not met** either.
- With about four rides per part, that check misses small effects. The swap test is the more sensitive one.

## Changed since the first version

1. The test driver uses the action button with some sense.
2. Wings are measured open. Folded wings had been measured before.
3. Balance changes self-righting, and a heavy head pulls the nose down in the air.
4. Every 400 studs or so there is a three-lane choice: fences (horns pass), logs (long legs pass), brambles (balls and shells pass). The action button can clear some of them.
5. Half the gaps have no boost strip. They are longer and drop further.
6. Wide animals have more drag for their weight.
7. Landings on the feet get a higher limit (64 against 52), and legs and open wings soften them.
8. A ride ends on the third hit. One rock no longer ends it unless the hit is extreme. The review suggested the second hit; with three the middle ride is 2,222 studs in 21 seconds, inside the plan's 15 to 35 seconds. With two it would be 1,462.
9. The server refuses rides more than 150 studs up, off the side, or faster than 220 studs a second on average.

One fault found on the way: the first long gap (2,800 studs) stopped 64 of 300 rides and almost nobody passed it. The far side is lower now, and gaps end 37.

## Not done

- No 30-rig drop test and no separate ball test.
- No phone, no second player, no real person. Nobody has judged whether it is fun.
- The test driver often dies at the same rock with the same animal, so real spread between runs is probably larger.
