# Status

**2026-12-23:** The ride works in LAB (place 140508645952423). Nothing is published and MAIN was not touched. Handbook read at commit 4812551.

## Works

- A greybox hill, built from a seed, about 5,800 studs long with three stretches.
- Any hybrid of the 80 animals turns into a physics rig that rides, loses parts and crashes.
- One player: ramp, launch, steer, one action button, follow camera, crash line, go again. The server measures the distance itself.

## How it was tested

- 20 crash-and-relaunch cycles in one playtest: same part count and mass every time, 60 fps on Ted's PC.
- Benchmarks: `research/ride-benchmark.md`.

## Not tested

- Phones, touch, gamepads, two players at once, and cheating.
- Whether it is fun. Ted decides.

## Next

Editor, saving with three slots, first session. Then zones, coins, upgrades (off by default in `Config.Features`). Purchases stay off.

## About `src/`

A copy of the scripts in LAB, exported by hand. Studio is where they run. Three collision groups (HDHybrid, HDRam, HDBreak) and `Players.CharacterAutoLoads = false` are set in the place itself.
The old game's scripts in LAB are parked in `ServerStorage` and were not changed.
