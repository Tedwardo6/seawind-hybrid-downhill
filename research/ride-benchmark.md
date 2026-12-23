# Ride benchmark, 2026-12-23 (fourth version, normal and harder Forest)

Every row is one random hybrid riding the real hill in a LAB playtest, on the server, using the same `Ride.step` a player uses.
Raw rows: `ride-benchmark.csv` (normal) and `ride-benchmark-hard.csv` (harder Forest), 300 hybrids each, seed 202, hill seed 7. The version before is in commit fc14b5b.

The **human** test driver decides about three times a second, aims badly, does something random 15% of the time, and presses the button about two times in three when it would help. It is a guess at a casual player, not measured from people.

Changed since the last version: ramming with horns no longer clears logs, only fences and rocks.

## 300 random hybrids

| | 10% | middle | 90% | reached the end |
|---|---|---|---|---|
| Normal, distance | 1,461 | 2,592 | 4,751 | 13 |
| Harder Forest, distance | 1,234 | 2,591 | 4,417 | 7 |
| Normal, seconds | 15 | 26 | 46 | |
| Harder Forest, seconds | 13 | 25 | 46 | |

None exploded, none stopped under 150 studs.

## Hits for every 1,000 studs

| | Backyard | Farm | Forest |
|---|---|---|---|
| Normal, full rides | 1.03 | 2.08 | 1.15 (49 hits) |
| Harder Forest, full rides | 1.14 | 2.13 | 2.36 (66 hits) |
| Normal, 150 rides started at 4,700 | | | 1.60 |
| Harder Forest, 150 rides started at 4,700 | | | 2.54 |

On the normal hill the Forest is easier than the Farm. The harder one is a little harder than the Farm. The aim was 3 to 4 hits, **not met**.
Six versions were tried. Gate rows 160 studs apart gave no more hits than 200, so the chosen one is rows 200 apart, 110 after a gap, and twice as many chances for trees and rocks.

## Upgrades

120 rides a row (60 animals, 2 rides), same animals and luck, normal hill. Average change against no upgrades (2,378 studs). "Give or take" is two standard errors.

| Level | Launch | Repair | Toughness |
|---|---|---|---|
| 1 | | +57, give or take 312 | |
| 3 | | | **+743 (+31%)**, 267 |
| 5 | -98, give or take 274 | | |
| 10 | -11, give or take 300 | +92, give or take 246 | **+1,877 (+79%)**, 267 |
| 20 | **+370 (+16%)**, 296 | +153, give or take 282 | **+2,772 (+117%)**, 350 |

Only the bold ones are clear of chance. **Toughness is the only upgrade worth buying early.** Repair shows no proven gain at any level, and Launch only at 20.

## Does the right animal for a gate pay off?

100 pairs a gate, one animal that fits and one that doesn't, same luck. Middle distances.

| Gate | Fits | Doesn't | Farther | Wins |
|---|---|---|---|---|
| Fence (horns) | 2,592 | 2,222 | +17% | 74% |
| Log (long legs) | 2,631 | 2,074 | +27% | 70% |
| Brambles (round, shell) | 2,592 | 2,078 | +25% | 71% |

Winning two of three pairs is met. Going 40% farther is not.

## Do the zones want different animals?

80 animals, 6 rides each from the top of each zone, two hits, distance counted to the end of that zone.

| Zones | Best 8 in both | Best 16 in both | Correlation |
|---|---|---|---|
| Backyard and Farm | 3 | 7 | 0.50 |
| Farm and Forest | 0 | 3 | 0.25 |
| Backyard and Forest | 2 | 5 | 0.52 |

The best animals differ between zones, most between Farm and Forest. Some of the difference is luck, because six rides is few. This was not run against a repeat of the same zone, so how much is luck is unknown.

## Swapping one part at a time

Not rerun. The table is in the version in commit fc14b5b, and is from before the gate and ram changes.

## Pacing

An estimate, not player data: `tools/pacing_sim.py` on branch `claude/project-thread-el1qfc`, run on each csv. Middle player, minutes:

| | Farm | Forest | End of the hill |
|---|---|---|---|
| Normal | 2 | 9 | 12 |
| Harder Forest | 2 | 9 | 17 |
| Normal, a player who buys Toughness first | 2 | 6 | 8 |
| Harder Forest, a player who buys Toughness first | 2 | 6 | 12 |

It guesses how fast people improve and what they buy.

## Not done

- No real person has played it. Nobody has judged whether it is fun.
