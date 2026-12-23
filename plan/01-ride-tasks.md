# Build tasks 1 to 6: the ride

Everything here goes in LAB (place `140508645952423`), under one folder per service named `HD`. Nothing in MAIN or the live game.
All numbers are starting values to tune, not findings. Put every one of them in `ReplicatedStorage.HD.Config`.

Build in this order. Each task ends with a pass check. If a check fails twice for the same reason, write down why, use the fallback, and move on.

## Rules that shape all six

- **One ride function.** `Ride.step(state, input, dt)` applies the forces for one step. The live client calls it from `RunService.PreSimulation`. The test harness calls the same function. Never keep two copies.
- **Forces act in the hill's frame, not the animal's.** The animal rolls and tumbles, so "left" must mean left across the hill. Steering is a sideways force at the centre of mass plus a small turning torque.
- **Forces scale with mass.** Express everything as an acceleration, then multiply by `AssemblyMass`. Weight then changes momentum, impacts and tipping without breaking steering.
- **Distance is measured along the hill's centre line**, not in a straight line, so sideways travel and bouncing don't score.

## Task 1. Hill and path

- A centre line made of points, with functions `Path.at(distance)` and `Path.project(position)`. The second returns distance along, offset sideways, and direction.
- About 3,600 studs long, 60 to 80 wide, average slope 15 to 22 degrees, in three stretches: easy, bumps and gaps, obstacles. No flat longer than about 40 studs. Raised edges, not walls, so falling off is possible but not common.
- **Keep the whole hill above Y = 0.** The drop is over 1,000 studs, and parts below `FallenPartsDestroyHeight` (often -500) are deleted.
- **Check `StreamingEnabled`.** A client-simulated animal will fall through ground that hasn't streamed in. For the toy, turn it off. For the full game, keep collision slabs in a model with `ModelStreamingMode = Persistent` and stream only the scenery.
- **Pass:** a plain ball released at 9 start positions reaches the bottom every time without leaving the hill or passing through it.

## Task 2. Stats from geometry

`Stats.fromPart(part, slot)` reads size, volume and shape. No per-animal typing. An optional override table lives in our config.

- From each part: bounding size, mass (volume times one density, limited to a range), centre of mass, roundness (smallest divided by largest dimension), length.
- For the whole hybrid: total mass, centre of mass height divided by half stance width (**tip score**), leg length, wing area, head mass divided by body mass (**nose score**).
- Limit each stat to the 5th to 95th percentile across all parts, so one odd mesh can't break the ride.
- **Pass:** the import check runs over every part in `FossilParts` and prints a table. It lists by name any part with no geometry, no attachment or an extreme value. Record how many parts passed.

## Task 3. Physics rig

- One hidden root collider for the body: a ball if roundness is above about 0.75, otherwise a block or a horizontal cylinder. At most 8 colliders in total. Legs get simple capsules or thin blocks. The head gets one ball.
- Mason's visible parts: `Massless = true`, `CanCollide`, `CanTouch` and `CanQuery` all false, welded to the colliders. A part is only treated as massless if it is **not** the assembly root, so give the root collider a high `RootPriority`.
- The server builds the rig and calls `SetNetworkOwner(player)` on the root. Clients can't call it. Do this after unanchoring, because anchored parts can't have an owner set.
- Put hybrids in a collision group that ignores other hybrids and characters.
- Leave out the player's avatar at first. A Humanoid in the assembly fights the physics. The camera follows the hybrid. Set `player.ReplicationFocus` to the rig.
- **Pass:** 30 random hybrids dropped from 10 studs settle within 3 seconds, with no speed above 60 studs/s and no NaN.

## Task 4. How each slot changes the ride

| Slot | Rule | Guard |
|---|---|---|
| Body | Round rolls with low friction. Boxy slides with more friction. | Friction stays between 0.15 and 0.6 |
| Legs | Raise the body. A hop impulse on hard landings. A high tip score means tripping. | Hop at most every 0.6 s |
| Back extra: wings | Lift grows with wing area and forward speed squared | **Lift never exceeds 0.85 of weight**, so nothing flies forever |
| Back extra: other | Shell raises the pop threshold. Spikes add sideways grip. | One effect per part |
| Head | Its mass sits forward and high, so big heads nose-dive | Nose score limited |
| Tail | Turning and pitch damping that grows with length | Damping limited so it can't fully stabilise |
| Head extra | Horns break marked obstacles with a small speed cost | Only props tagged breakable |

- **Pass:** for each slot, swap only that part between its smallest and largest value on 5 base hybrids, 3 runs each. The swap must visibly change at least one of: distance, airtime, rotations, time upright. List any slot where nothing moves by 15% or more.

## Task 5. Controls, crash and relaunch

- **Control A:** hold or drag left and right. **Control B:** the same plus one action button. The button does flap for wings, hop for legs, ram for horns, otherwise tuck. A switch on screen changes between them.
- Limit sideways acceleration to about 45 studs/s², fading above about 120 studs/s.
- **Detect a crash from the change in velocity**, not from `Touched`. Each step, compare the change with what gravity and our own forces explain. Above about 35 studs/s, pop one part. Above about 70, end the run.
- **Run also ends** when speed stays under 4 studs/s for 1.5 s, the animal leaves the hill, or 120 s pass.
- **Never take the rig apart.** On a pop, hide the real part and throw a local copy that doesn't collide with hybrids. Keep at most 12 copies and remove them after 3 s. Relaunching then only means showing the parts, zeroing velocity and moving the rig to the start.
- One line says what went wrong. Pick it from the measured cause: tip score, nose score, hard landing, obstacle, edge or stopped.
- The relaunch button appears at the moment of the crash and works at once. The replay camera never blocks it.
- **Pass:** 20 crash-and-relaunch cycles in a row, no errors, no leftover copies, same mass and part count each time. Log the time from crash to controllable: the middle value should be under 3 s and the longest under 4 s.

## Task 6. The benchmark

**Use `workspace:StepPhysics(dt)` in Edit mode.** It advances physics without pressing Play, so 60 seconds of riding need not take 60 real seconds. It is Studio-only (plugin security), so first confirm in one call that `execute_luau` is allowed to use it.

- Loop: `Ride.step(...)`, then `workspace:StepPhysics(1/60)`. Game scripts don't run in Edit mode, which is why the ride function must be callable directly.
- Don't pass a parts list. Anything outside the list is treated as anchored.
- `task.wait()` at least every 0.5 s of real time and write progress to a `StringValue`. Long calls block Studio and time out after 60 s.
- `require` keeps old code between calls. Load the current source or clone the module first.
- **Fallback:** press Run and simulate 20 side-by-side lanes at once.

**Runs:**
1. *Repeatability:* 10 designs, 5 runs each, no steering. Report the spread, so later differences can be judged.
2. *Spread:* 400 random hybrids with a simple bot that steers to the centre line. Fixed random seed, recorded.
3. *Dominance:* the best 20 designs again, 5 runs each. Then swap each of their parts for a random one to see which part carries them.
4. *Control value:* 40 designs with no steering, the bot, and random steering.

**Save to `research/ride-benchmark.md`** with the seed, the config and one CSV row per run.

| Check | Aim |
|---|---|
| Explodes (speed above 400, NaN, or through the ground) | 0 |
| Stuck in the first 150 studs | under 5% |
| Still going at 120 s | under 1% |
| Longest 10% compared with the middle distance | 2 to 5 times |
| Finishes the hill on random parts | under 5% |
| Same part in the best 5% of designs | in no more than 25% of them |
| Bot steering compared with none | at least 20% farther |
| Middle run length | 15 to 35 s |

The last row is a design guess: short enough to go again at once, long enough for something funny to happen. Report the numbers even when they miss. Studio's frame rate here says nothing about phones.

## Sources

- [Network ownership](https://create.roblox.com/docs/physics/network-ownership): the server owns anchored parts, assigns owners, and can't verify what an owner sends.
- [Movement validation](https://create.roblox.com/docs/scripting/security/network-ownership)
- [WorldRoot.StepPhysics](https://create.roblox.com/docs/en-us/reference/engine/classes/WorldRoot.md) and its [announcement](https://devforum.roblox.com/t/new-stepphysics-plugin-api/3093140)
- [Workspace](https://create.roblox.com/docs/en-us/reference/engine/classes/Workspace.md): streaming, fall height
- Handbook commit `4812551`: long calls block Studio, stale `require`, 15 fps Play, slow-motion physics
