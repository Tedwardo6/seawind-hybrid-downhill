# Ride review, round two, 2026-12-23

**Followed by [round three](ride-review-3.md).** The pacing table below used an older ride and an older script.

Reviewed `physics/toy` at commit `a2e8c33`: the code by reading it, the 300-ride table by recalculating it. **Nothing was run in Studio for this review.** "Likely" marks what the code or data suggests but only Studio can prove.

**Verdict: start zones and unlocks now. Build coins and upgrades too, but leave prices open until the upgrades are measured.** The ride is steady: 300 rides, none exploded, middle ride 2,222 studs in 21 seconds. The first-round fixes to the button, wings, gate lanes and distance checks are in the code.

## 1. Drop the 50% design target

It was a number I picked in round one without checking what it meant, and it is a bad target.

- **It can't be measured at this size.** With 24 animals and 5 runs each, the result is uncertain by about 10 points either way. 29% and 34% are the same result.
- **It barely changes what a player sees.** At 34% the better of two animals wins a single ride about 70% of the time. At 50% it wins about 75%.

**Use this instead:** for each kind of gate, pick 10 animals that fit it and 10 that don't, 10 runs each on matching seeds. The fitted group should go at least 40% farther at the middle and win about two of three paired rides. These two numbers are my proposal. Adjust them if they feel wrong in play.

## 2. "Every part changes the ride" is only partly shown

The swap test uses 8 base animals and 6 runs a side, makes 21 comparisons, and reports no uncertainty. I estimate distance wobbles by about 7% by chance, so with this many comparisons a few 12 to 15% changes are not proof.

| Part | Evidence |
|---|---|
| Legs, head, wings | Solid in the swap test |
| Body | Plausible: 30% fewer rotations, no change in distance |
| Horns, shell, tail | Not shown yet: +15%, +12% and 19% fewer rotations |

In the 300 random rides only legs beat chance for distance (p = 0.02). Wings and other back parts are borderline (0.09). Head, body, tail and horns do not. The swap test also ran before the last gap change, so it needs one more run, printing each paired difference with its standard error.

## 3. What would raise design's influence most

**Only half of all hits come from the three-lane gates.** The rest come from rocks, bumps and landings, which punish every animal alike. Balls show the problem: they hit fewer gates (0.20 a row against 0.36) but take more other hits (0.87 per 1,000 studs against 0.54), so they go no farther.

1. **First contact with a rock or bump, and a landing on its feet, should cost speed, not a hit.** Worst spots: about 1,200 studs (54 hits, mostly upright, likely the landing after the first gap), 720 (47, a rock), 2,640 (40, a bump), 2,050 (23) and 1,350 (20).
2. **The gap near 2,800 is still a wall.** Of 70 rides that reach 2,700, 43 end by 3,000. It is a good wing test (8 of 11 winged animals pass, 20 of 59 others), but missing it should cost a hit or take a slower side route, not end the ride.
3. **Every gate can be skipped.** Lanes reach 36 studs from the middle, but the track continues to 46. Extend the outer lanes to the edge.

## 4. Saving: fix before any real player data

Found by reading. Only the fake store has been tested, so none of these has been seen happening.

1. **Shutdown can lose a save.** `BindToClose` counts only players still in `P`, but `PlayerRemoving` removes them first. Count every save in flight and wait for that.
2. **A busy profile means a whole session unsaved.** A lock lasts 150 seconds, but loading gives up after about 24. Keep retrying past the lock time, and retry the final save.
3. **Autosave can stop.** It loops over `P` while waiting inside the loop, so a player joining can break it, and locks then expire. Loop over a copy.
4. **A quick rejoin to the same server can read old data.** Wait for that player's outgoing save before loading.
5. **Nobody is told when saving is off.** `NotSaving` is set but never shown.
6. **A slow load delays the first launch.** Let the player ride the starter while it loads.

Good: a failed load never overwrites data, Studio uses a fake store, and designs are checked before saving.

## 5. Editor

1. Closing with X silently throws changes away. Apply them, or ask.
2. Changing slot ignores a failed apply, so the change can vanish.
3. Locked parts are hidden. Show silhouettes with "Reach the Forest", because they are the reason to go farther.
4. The list comes from `Animals.list`, but random hybrids come from `FossilParts`. A new animal from Mason that isn't in `Animals.list` won't appear in the editor.

The builder reports 300 part swaps without an error. It hasn't been used on a phone.

## 6. Zones and coins

**Three equal zones of about 2,330 studs on the 7,000-stud hill.** This follows from the ride: about 740 studs per hit, two hits at the start once upgrades are on, so the middle ride is about 1,460 and 1.6 times that is 2,340.

**One change to coins: an extra hit every 3 Toughness levels, not 5.** Hits decide distance, and at 5 the first extra one comes far too late. Model medians, in minutes of play:

| Price rise, levels per hit | First extra hit | Farm | Forest | End of hill |
|---|---|---|---|---|
| 30%, 5 (now) | 53 | 3 | 19 | 54 |
| **30%, 3** | **9** | **3** | **13** | **26** |
| 25%, 3 | 8 | 3 | 12 | 26 |
| 20%, 3 | 7 | 3 | 11 | 23 |

Keep 0.03 coins per stud, first price 60 and the 30% rise. Run it with `python3 tools/pacing_sim.py`.

**These are estimates.** Studs per hit, speed and spread are measured. Player practice and the worth of Launch and Stamina are guesses. Launch likely does almost nothing, because rides settle near 101 studs a second however they start. Before setting prices, run the bench at levels 0, 10 and 20 of each upgrade. Any upgrade that adds under 10% at level 20 should be changed or cut.

## Order of work

1. Section 3, then the three saving fixes at the top of section 4.
2. Zones and unlocks. They don't depend on section 3 being perfect.
3. One bench run: 300 rides, the swap test with uncertainty, the fitted-animal test, and the upgrade levels.
4. Set coin prices from that run.

After that, stop tuning the ride with bots. The next useful evidence is Ted on a phone.
