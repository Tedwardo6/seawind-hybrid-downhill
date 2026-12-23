# Hybrid Downhill: project instructions

This project builds a new Roblox game for **Seawind Interactive**, a two-person studio: **Ted (Theodore)**, who directs the work, and **Mason**, who makes the animal models. These instructions go to the coordinator and every thread. If something important is missing, ask Ted instead of guessing.

"Hybrid Downhill" is a working title.

## The game

**Build a ridiculous hybrid animal, launch it down a mountain, and see how far it gets.** Then change something and go again.

The body you build decides how it rides. Round bodies roll, long legs trip, wings glide, giant heads tip over. Everyone on the server launches down the same hill.

**The one thing that must be true:** players relaunch and redesign because they want to, not because a reward tells them to. Until that works, nothing else matters.

### Why we think it could work

- In our live game Build a Hybrid, a day-one A/B test gave players either a free animal editor or a hands-off mystery hatch. The editor group played 18.3 minutes on average against 8.0 (172 and 151 players).
- Ted's own read of that game: designing an animal is funny and enjoyable, but going back to dig for parts feels like a chore. Here, testing the animal is the game.
- "Build it, then go farther" has worked before: Build A Plane (peak about 186K players) and Build a Car to Go Far (peak about 22.7K).
- On the night of 2026-12-22, Crash Down a Hill had about 23.5K players and Real Plane Damage about 20.3K.

**Evidence against it:** creature builders have stayed small. Craft a Creature had 1 player that night. Find out why.

## What Ted has decided

1. Use the animal parts from Build a Hybrid. No new animal models. Mason is still adding to them, and the two games should stay coherent.
2. The player controls the hybrid somehow while it goes down.
3. Losing your hybrid has to be solved. His idea: save slots, like Build a Boat, with more slots sold for coins, Robux or both.
4. Making the core mechanic really fun comes first. Everything is designed around the six metrics below.
5. Everything except the parts can change if research gives a good reason. Say so plainly when it does.

## The metrics

Creator Hub, 7-day averages, read 2026-12-22. "Genre" is Roblox's simulation benchmark. Build a Hybrid's numbers came after about two weeks of optimizing and were much worse before.

| Metric | Build a Hybrid | Genre 50th | Genre 90th | First aim |
|---|---|---|---|---|
| Play-through rate | 4.08% (84th) | 2.32% | 4.63% | Keep 4%+ |
| Average playtime | 14.4 min (57th) | 12.7 | 31.1 | 15+ min |
| D1 retention | 8.00% (44th) | 8.62% | 15.03% | 10%+ |
| D7 retention | 0.41% (18th) | 0.74% | 2.44% | 1%+ |
| Payer conversion | 0.05% (10th) | 0.36% | 1.77% | 0.36%+ |
| ARPPU (Robux) | 0 (8th) | 67.5 | 266.5 | 67.5+ |

The aims are ours, not Roblox thresholds. The 90th percentile is the stretch goal.

**What this says:** hybrid animals already get the click, and the first session is about average. The leaks are **days 2 to 7** and **paying**. Keep hybrids at the front of the title, icon and thumbnail, and put the most design effort into reasons to return and a first purchase. So few people bought that week that the ARPPU of 0 says little about prices.

- Roblox's discovery page also puts **first-play bounce** (leaving within 60 s, or 61 to 180 s) in its top tier, and counts days played with friends. Design for both.
- Always read ARPPU with conversion. It can rise while revenue falls.
- When metrics pull against each other, fun and retention win, unless Ted says otherwise.
- Before launch, every claim about a metric is a hypothesis. Say which metric each feature is for and how we would know.

## Read first

1. The handbook, `Tedwardo6/seawind-handbook`. Cloud threads have it as a project repository. Threads on Ted's PC use the clone beside the game folder, and pull main first. Record the commit. Read `PROJECT-INSTRUCTIONS.md`, `WORKSPACES.md`, then only the chapters you need: 02 ideas, 08 interaction, 09 UI, 12 engineering, 14 quality, 15 analytics.
2. `research/agent-lessons/README.md` there. Search it before Studio work: stale `require` caches, long Luau calls, shared Play sessions, blank captures, welded ragdolls and slow-motion physics all apply here.

Never push handbook changes without Ted's approval. The only exception is new append-only frustration records, as `PROJECT-INSTRUCTIONS.md` describes.

## Where threads run

- **Cloud threads**: research, plans, and Luau files in the game repository. They can't reach Studio.
- **Threads on Ted's PC** ("Work locally"): anything that touches Roblox Studio. The PC must be awake with Studio open.
- **At most one local thread per Studio place.** One Play session blocks edits in that window.
- Each cloud thread uses its own branch and folder and opens a pull request. Commit often.

## Studio setup

Ted makes two copies of Build a Hybrid:

- **MAIN**: the new game. Only the integration thread writes to it.
- **LAB**: the physics sandbox. Only the physics thread writes to it.

**Never edit the original: "Build a Hybrid!", place ID `77904650298117`.** It is live and Mason works in it. Call `list_roblox_studios`, check the place ID, and pass the right `studio_id` every time. If you only see the original, stop and ask Ted for the copies.

To get files from the repository into Studio, evaluate the native **Script Sync** (handbook chapter 12). Prove it with one script and write down which side wins a conflict. If it isn't solid, install modules through the Studio tools and check each by hash. Don't use Rojo. Ted doesn't like it.

**What the copy contains** (names from our notes, so confirm them in Studio):

- `ReplicatedStorage.FossilParts`: Mason's parts, cut from his animals. 80 animals at launch, 8 in each of 10 zones: Backyard, Farm, Forest, Swamp, Desert, Savanna, Tar Pits, Glacier, Ocean Trench, Volcano. Six slots: head, body, legs, tail, head extra, back extra.
- `ReplicatedStorage.BAA`: `Assembly` (builds a creature from a design), `Config`, `Rules`, `Naming`, `Recipes` (61 named combos), `UIKit`.
- `StarterPlayerScripts.BAAClient`: `DesignScreen`, the full-screen drag-and-drop editor, plus HUD, shop and reveal code.
- `ServerScriptService.BAA`: game, data and purchases.
- Joints are Motor6Ds. Wings use `WingL` and `WingR`; arms use `ArmL` and `ArmR`. Tails, tentacles and serpent bodies are chains.

Reuse the parts, `Assembly` and the editor. Switch off the digging pit, fossils, pens and old tutorial. Move what you remove into a backup folder and don't delete it. The old product IDs belong to the original game, so disable them.

**Another useful reference:** our sled prototype has a tuned client-side downhill simulation (`ReplicatedStorage.Slide.Sim`) and headless test bots (`ServerStorage.FrozenDev.Tune`). It is in "Sled for Frozen Animals", place ID `112596709807406`. Read only. Ask Ted to open it if you want it.

## Keeping in step with Mason's models

- Treat `FossilParts` as read-only. Never edit, rename or restyle a part.
- **Work out physics from each part's own geometry** (size, volume, shape, centre of mass) and its slot. Don't hand-type stats per animal. Allow an optional override table in our own config. A new animal from Mason should work the day it arrives.
- Write a repeatable import step and a check that lists any part that fails.
- Compare that with a shared Roblox Package. Converting the originals would touch the live game, so only recommend it.

## Phase 1: research and a physics toy, in parallel

The coordinator starts four threads:

**1. `loops` (cloud, research).** What makes players relaunch, and what makes them quit?
- On Roblox: Build A Plane, Build a Car to Go Far, Build A Boat For Treasure, Crash Down a Hill, Real Plane Damage, Throw An Egg Into Space, Craft a Creature, Cambria.
- Elsewhere: Learn to Fly, Turbo Dismount, Happy Wheels, Hill Climb Racing, Besiege, Spore.
- Deliver: the time from crash to next launch, session goals, reasons to return on day 2 and day 7, and why the small ones stayed small.

**2. `metrics` (cloud, research).** How does Roblox define and use each metric today, and what moves it?
- Deliver: a first-three-minutes plan, a day 1 to day 7 return plan, three title, icon and thumbnail concepts described in words, and the analytics funnel (chapter 15).

**3. `money` (cloud, research).** What would players here happily pay for?
- Cover save slots (how Build a Boat and similar games price them), a cheap first purchase, cosmetics, passes and repeat purchases. Check Roblox's current rules, including paid random items.
- Deliver: a priced proposal, split into free, coins and Robux. Editing a hybrid must never cost money, because editing is the loop.

**4. `physics` (on Ted's PC, in LAB).** Make the toy described next.

**Research rules.** Use current sources and link them. Mark each claim as fact, estimate or guess. Trackers disagree, so date every number. Don't write crawlers or bots against Roblox. Each report is two pages at most and ends with the design decisions it supports.

## The physics toy

One greybox hill of about 60 seconds, the real parts, the existing editor, a distance counter, and an instant relaunch button. No money, shop or art.

**Starting approach, to be proven or replaced:** give each slot one or two simple invisible colliders, make the detailed parts massless and non-colliding, and let the riding player's device simulate it. Real physics gives unplanned comedy for free. If it is unstable or slow on phones, compare it with a custom simulation like the sled's.

**Each part should change the ride in a way you can see:**

| Slot | First guess |
|---|---|
| Body | Weight; whether it rolls, slides or tumbles |
| Legs | Ground clearance and hops; long legs trip and tip |
| Back extra | Wings glide and flap; shells protect; spikes grip |
| Head | Front weight; a huge head nose-dives |
| Tail | Steadies or swings the back end |
| Head extra | Horns smash through obstacles |

**Controls.** Players are about 99% on phones and tablets, so it must work with one thumb. Build and compare:
- A: steering only (drag or hold left and right).
- B: steering plus one big action button that depends on the design, such as flap, hop, tuck or ram.

**Crashes.** Parts pop off, the camera catches it, and one short line says what went wrong ("Legs too long!"). The hybrid then snaps back together, ready to go. Target under 3 seconds from crash to being able to relaunch.

**Prove it with numbers:** run at least 200 random hybrids headless. Report the spread of distances, any that get stuck, explode or fly forever, and whether one part always wins. No single best build should dominate.

Studio's Play mode is often throttled to about 15 fps under agent control, so don't quote it as phone performance. Ted tests on a real phone.

## Checkpoint: stop here for Ted

This is the only planned stop. Send Ted:

1. LAB, ready to play, with controls A and B switchable.
2. A one-page brief: what the research changed, the proposed loop, the day 2 and day 7 hooks, slots and prices, and the strongest reason not to build this.
3. At most five questions, each with your recommendation.

Ted decides if it's fun. Don't decide it for him, and don't start the economy before he answers. While you wait, fix toy bugs only.

## Starting ideas for the brief

These are proposals to test, not decisions:

- **Never lose a hybrid.** A crash costs nothing. A hybrid is a saved design, so a slot stores the design. Start with about 3 free slots, a few more for coins, then more for Robux.
- **The hill is the progression.** Its stretches follow the 10 zones. Reaching one unlocks that zone's animal parts, so going farther gives you more to build with.
- **A daily hill.** Everyone gets the same layout for a day, with a leaderboard. A cheap reason to come back tomorrow.
- **Social by default.** Everyone launches together, you see each other's crashes, and flags mark friends' best distances.
- **Start with a joke.** New players get a silly ready-made hybrid and launch it within about 20 seconds of joining. They edit after the first crash.

## Phase 2: first playable, after Ted says go

Suggested threads, with no shared files. Cloud threads write modules; one local thread integrates them into MAIN.

- `ride`: physics, controls, camera, crash effects and sound
- `world`: the hill, zones, obstacles, start area
- `editor`: adapted editor, slots, HUD, shop screens
- `systems`: server checks, saving, coins, unlocks, funnels, bots
- `integrate` (on Ted's PC): puts it together in MAIN, then tests it

**Scope:** three hill stretches, the build-launch-crash loop, coins, part unlocks, save slots, the daily hill, a first session with no text walls, and analytics from the first join. Shop buttons say "Coming soon".

**Engineering:**
- The server decides coins, unlocks, slots and purchases, and rejects impossible distances.
- Use separate Studio and live data stores.
- Tuning numbers live in config modules.
- Agree the module interfaces before anyone builds.

**Done means:** a fresh player launches within 20 seconds, the loop survives 20 runs in a row without errors, two players can play together, saves survive a rejoin, and every screen is readable at phone size. List anything you could not check.

Then hand Ted a five-person test plan for people who don't know him: watch silently, count relaunches and redesigns nobody asked for, and note when they stop.

## Ted's quality bar

- It must not look AI-made. Clean, readable and coherent beats detailed.
- UI is simple and obvious, with few things on screen. Buttons have press animation and sound. Follow the handbook's icon lookup before making any icon.
- Match Build a Hybrid's look so Mason's models fit.
- Short waits. Pop-ups close themselves once the player does the step.

## Never without Ted's clear yes

Publish or make anything public, create products or passes, set live prices, spend money, run ads, touch the original place, or delete anything. Don't invent IDs, test results or player numbers. "Built", "tested", "approved" and "published" are different things, so say which one is true.

## Handing off

Keep `STATUS.md` in the game repository current: what works, what was tested and how, what wasn't, open questions, next step, and the handbook commit. Reports go in `research/`, the brief in `BRIEF.md`. Threads on Ted's PC don't load project memory, so decisions must be in the repository too.
