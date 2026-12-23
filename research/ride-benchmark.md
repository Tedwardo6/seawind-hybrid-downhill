# Ride benchmark, 2026-12-23

Every row is one random hybrid riding the real hill in a LAB playtest, on the server, using the same `Ride.step` a player uses.
Raw rows: `ride-benchmark.csv` (300 hybrids, seed 202, hill seed 7, settings as in `src/ReplicatedStorage/HD/Config.luau`).

## Test drivers

- **human**: decides about three times a second, aims badly, and 15% of the time does something random. A guess at a casual player, not measured from people.
- **player**: steers around the next hazard every frame. Close to an ideal driver, so its distances are optimistic.

Steering only (control A) unless stated.

## Final run: 300 hybrids, human driver

| | 10% | middle | 90% | longest |
|---|---|---|---|---|
| Distance (studs) | 1,173 | 3,767 | 5,789 | 5,790 (the end) |
| Time (seconds) | 11 | 35 | 56 | 78 |

- Average speed 102 studs a second. 34 of 300 reached the end. None exploded and none stopped under 150 studs.
- Ended by: rock 138, tumble 51, finish 34, fence 31, bump 23, tree 16, legs 4, gap 1, landing 1, log 1.
- No single part dominates. Among the 30 longest rides, the most common part appeared 3 times. ("No accessory" is more common, because about half of all hybrids have none.)
- Strong-looking parts, 8 to 10 samples each, so treat as hints: dolphin head (middle 5,671), seal body (5,456), scorpion legs (5,392). Weak-looking: bat legs (1,176), octopus body (2,027).

## Other hills (100 hybrids each, human driver, seed 101)

| Hill seed | 10% | middle | 90% | finished |
|---|---|---|---|---|
| 7 | 1,991 | 4,197 | 5,789 | 19 |
| 21 | 1,515 | 2,983 | 5,702 | 8 |
| 5 | 1,583 | 2,559 | 5,601 | 9 |

## Same animal, five runs (24 hybrids, start shifted up to 2 studs)

| Driver | Average | Spread between runs of one animal | Spread between animals |
|---|---|---|---|
| player | 5,147 | 724 | 810 |
| human | 4,069 | 1,275 | 1,001 |

With a clumsy driver, luck and steering matter more than the design. With a good driver the two are about equal. That is the main weakness of the ride today.

## Steering only (A) against steering plus a button (B)

40 hybrids, 2 runs each, human driver. A: middle 2,937. B: middle 2,026.
The B test driver presses the button on a fixed one-second rhythm and ignores what is ahead, so this shows that blind pressing hurts. It does not show which control is better. A person has to try both.

## Changed because of these runs

- Balls had too much friction and stopped: body friction 0.5 to 0.18. Ball bodies now ride about as far as others.
- Shells were too strong: toughness bonus 1.35 to 1.12.
- Logs stacked near 2,000 studs ended about half of all runs. Now at least 260 studs apart, and upright legs step over them.
- Nothing is placed within 130 studs after a bump.
- One rock hit ended most runs. The run-ending hit strength went from 78 to 96, so a first hit more often costs a part.

## Not done

- An earlier 400-hybrid run used older settings and is left out here.
- No swapping of single parts on the best 20 animals, no 40-design control comparison, no 30-rig drop test, no separate ball test.
- No phone, no second player, no real person. Nobody has judged whether it is fun.
- Rocks still cause 46% of endings, and the rock near 2,025 alone was hit 77 times.
