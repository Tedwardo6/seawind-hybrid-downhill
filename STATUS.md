# Status

**2026-12-23:** The ride, the editor and saving work in LAB (place 140508645952423). Nothing is published and MAIN was not touched. Handbook read at commit 4812551.

## Works

- A hill built from a seed, about 7,000 studs long, with three-lane choices, gaps, rocks and ramps.
- Any hybrid of the 80 animals turns into a physics rig that rides, loses parts and crashes.
- Ramp, launch, steer, one action button, follow camera, crash line, go again.
- The editor from Build a Hybrid without fossils, income and purchases, with three saved hybrids and plain words for weight, balance, glide and which lanes the animal passes.
- After a crash, CHANGE SOMETHING opens the editor on the part that was to blame. Crash to changed hybrid on the ramp takes three taps.
- Saving with one owner at a time. If loading fails the player can still play and nothing is written. New store name `HD_Players_v1`.

## How it was tested

- 20 crash-and-relaunch cycles: same part count and mass every time. Client and server distance within 3 studs in all 20.
- 300 part swaps through the editor, 50 per slot: none failed, one rig left, no errors.
- 12 saving checks on a fake data store. **Real data stores were never used**: Studio has no access to them, and that setting was not changed.
- Cheats tried from a real client: teleport, fast hops, flying high, broken numbers, five finishes, 50 relaunches at once. None changed the best score.
- Ride benchmark: `research/ride-benchmark.md`.

## Not tested

- Phones, touch, gamepads, two players at once, real saves.
- Whether it is fun. Ted decides.

## Next

First session, zones, coins, upgrades (off by default in `Config.Features`), playing together. Purchases stay off.

## About `src/`

A copy of the scripts in LAB, exported by hand. Studio is where they run. Three collision groups (HDHybrid, HDRam, HDBreak) and `Players.CharacterAutoLoads = false` are set in the place itself.
The old game's scripts in LAB are parked in `ServerStorage` and were not changed. `Editor` and `LookEditor` are copies made from there.
