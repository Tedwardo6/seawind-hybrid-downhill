# Ride benchmark, 2026-12-23 (third version, with upgrades)

Every row is one random hybrid riding the real hill in a LAB playtest, on the server, using the same `Ride.step` a player uses.
Raw rows: `ride-benchmark.csv` (300 hybrids, seed 202, hill seed 7). Earlier versions are in commits be882f3 and a2e8c33.

The **human** test driver decides about three times a second, aims badly, does something random 15% of the time, and presses the button about two times in three when it would help. It is a guess at a casual player, not measured from people.

## 300 random hybrids

| | 10% | middle | 90% | longest |
|---|---|---|---|---|
| Distance (studs) | 1,332 | 2,591 | 4,748 | 7,210 (the end) |
| Time (seconds) | 13 | 24 | 47 | 80 |

- Average speed 100 studs a second. None exploded, none stopped under 150 studs. 11 reached the end.
- Ended by: fence 61, brambles 54, log 47, tumble 46, gap 41, rock 12, finish 11, bump 7, edge 6, legs 5, ramp 3, tree 3, head 2, stopped 2.
- The time goal was 15 to 35 seconds. The middle is inside it, the best tenth is over it.

## Does the right animal for a gate pay off?

100 pairs a gate, one animal that fits and one that doesn't, same luck.

| Gate | Fits | Doesn't | Farther | Wins |
|---|---|---|---|---|
| Fence (horns) | 2,818 | 2,222 | +27% | 74% |
| Log (long legs) | 2,592 | 2,221 | +17% | 66% |
| Brambles (round, shell) | 2,591 | 2,221 | +17% | 66% |

The aim was to win two of three pairs (**met**, just, for logs and brambles) and to go 40% farther (**not met**).
This is after a change: every second gate cleared by the animal's own part brings back one hit and one lost part. Before it, fitting won 58 to 60%.

## Upgrades

100 rides a row, same animals and luck. Middle distance:

| Level | Launch | Repair | Toughness | All three |
|---|---|---|---|---|
| 0 | 2,221 | 2,221 | 2,221 | 2,221 |
| 1 | | 1,833 (chance: it can't make a ride worse by design) | | |
| 7 | | | | 3,277 |
| 10 | 2,223 | 2,203 | 4,191 | |
| 20 | 2,820 (+27%) | 2,592 (+17%) | not rerun | 4,752 |

- The first versions of Launch (faster start) and Stamina added **nothing** at any level. Launch is now a protected start, 45 studs a level. Repair replaced Stamina.
- Launch and Repair do nothing you can see at the middle before level 10. Toughness is by far the best buy. A player may notice.
- With 100 rides a row, differences of 10 to 15% can be luck.

## Swapping one part at a time

8 base animals, 6 runs each side. Run **before** the gate change above, so read it as a rough guide. The last column is the difference divided by its standard error; above about 2.5 is unlikely to be luck.

| Slot | Distance | Clearest effect | Strength |
|---|---|---|---|
| Body | +18% | fewer rotations | 2.6 |
| Head | 0% | more rotations | 2.8 |
| Legs | +16% | distance | 2.0 |
| Tail | -7% | none proven | 1.4 |
| Horns | +28% | distance | 2.4 |
| Wings | -6% | more air time | 3.2 |
| Shell | +13% | air time | 2.6 |

On the 300 rides, `ride_check.py` finds only horns clearly above chance (p under 0.001). Horns are the strongest part by some way.

## Pacing

`tools/pacing_sim_v3.py` with these numbers and the planned prices (first 60 coins, +30% each): first upgrade after 1 minute, first extra hit after 6, Farm after 2, Forest after 4, **end of the hill after 9** for the middle player. It guesses how fast people improve. If it is right, the hill is too short to last.

## Not done

- No 30-rig drop test and no separate ball test.
- No real person has played it. Nobody has judged whether it is fun.
