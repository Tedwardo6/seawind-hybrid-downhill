# Build tasks 13 to 19: reasons to return, polish and release

LAB only. Numbers are starting values in `Config`.

## Task 13. Playing together

- Everyone launches down the same hill whenever they like. No waiting for rounds.
- Hybrids pass through each other. Bumping would add lag problems and let players ruin runs.
- Show every player's crash with fewer local copies (4 instead of 12), and none beyond 400 studs.
- A small flag marks each friend's and each server player's best distance. Passing one shows "You passed Mason!".
- Design for 8 players. Ted must set this in the game's settings.
- **Pass:** two test clients see each other ride, crash and relaunch. One leaving mid-run leaves nothing behind. Eight bot hybrids run together with no errors, and data sent per player is recorded.

## Task 14. Daily hill

- Pick obstacles and their order from the UTC date, so every server builds the same hill. **Scramble the date before using it as a random seed:** `Random.new((day * 2654435761 + 97) % 2147483647)`. Plain date seeds have given two days the same result before.
- Build it from tested pieces only. Never place pieces freely at random.
- **Part of the day:** everyone may use one part from a zone they haven't reached, today only. It gives them a new thing to build around.
- **Launch power, toughness and repair are switched off on the daily hill.** The board then compares designs and driving, not hours played.
- Leaderboard: one ordered data store per day, written only when a player beats their own best, read once a minute per server.
- **Pass:** 14 days in a row give 14 different hills, two servers build the same one, and the bot can get past the first 300 studs on all 14. Midnight during a run counts the run for the day it started.

## Task 15. Crash effects, sound and camera

- Order matters: hit sound, short camera shake, parts fly, one line of text, relaunch button. All inside one second.
- **Don't slow down time.** Slowed Roblox physics has frozen and launched parts before. Use camera and sound for drama instead.
- Follow camera: smooth position, always looks down the hill, never rolls with the animal. Widens with speed. Shake can be turned off.
- Sounds: launch, roll or slide loop by body type, hop, flap, pop, big crash, new best. Use sounds Ted already owns or has approved. Leave a silent slot where there is none.
- **Pass:** 50 crashes with no more than 12 local copies per player and none left over. No sound louder than the crash. Capture stills of each cause for Ted.

## Task 16. HUD and shop screens

- While riding: distance, best distance marker, action button. Nothing else.
- On the ramp: Launch, Edit, Upgrades, Daily hill, Shop. Look up every icon in the Seawind catalog first (handbook chapter 9).
- Match Build a Hybrid's look by reusing its `UIKit`. Press animation and sound on every button.
- Shop cards say "Coming soon" until Ted creates the products.
- **Pass:** captures at 667 by 375, 844 by 390, 1024 by 768 and 1920 by 1080, with nothing cut off and no button under 44 pixels. Thumb areas clear of Roblox's own buttons. Every button does one thing when tapped ten times fast.

## Task 17. Analytics

Events are sent only by the server and only appear from a published game. Names must not contain commas or quotes, or they vanish without an error.

**First-session funnel:** 1 Joined, 2 Controls ready, 3 First launch, 4 First crash, 5 Second launch, 6 Editor opened, 7 Part changed, 8 Launch after change. Farm reached and First upgrade are ordinary events, because logging a later step marks every earlier one as done.

| Question | Event |
|---|---|
| Do they relaunch unprompted? | `run_end`: distance, cause, seconds to next launch |
| Do they redesign because they want to? | `design_changed`: slot, and whether a hint was showing |
| Where do early leavers stop? | `left_early`: last step, under 60 s or 61 to 180 s |
| Why come back? | `daily_started`, `zone_reached`, `friend_passed` |
| Coins in and out | Economy events, after the change is saved |

At most 3 custom fields per event, 10 funnels, and 120 + 20 per player events a minute across the game. Combine runs into one event each.

- **Pass:** a full scripted first session prints each step once and in order. Mark dashboard arrival as **unverified** until a published test.

## Task 18. Purchases, switched off

- Build the shop and the granting code with empty product ids. Remove or disable every id from Build a Hybrid.
- One server script handles `ProcessReceipt`. It records the purchase id in the player's saved data together with the item, and only then confirms. A repeat of the same id grants nothing more.
- **Always read prices from Roblox, never type them in the interface.** New items join managed pricing by default, so players can see different prices.
- **Pass, with fake receipts:** one grant per purchase, a repeat grants nothing, a failed save grants later on rejoin. Real purchases stay **untested** until Ted approves.

## Task 19. Full review and handoff

1. Fresh profile: launch within 20 seconds, no errors in 20 runs in a row.
2. Two players for 10 minutes, then rejoin and compare saves.
3. Rerun the ride benchmark and pacing model with final values.
4. Go through handbook chapter 14's checklist: Pass, Fail or Unverified for each line.
5. Search the place for old product ids, old data store names, `print` spam and leftover test hooks.
6. Update `STATUS.md` and `BRIEF.md`. List what nobody has checked: phone speed, touch feel, sound by ear, dashboard, real purchases.

**Five-person test for Ted.** People who don't know him. Say nothing and watch 15 minutes each. Write down time to first launch, relaunches nobody asked for, redesigns nobody asked for, the moment they stop, and what they say. As a starting bar, at least 3 of 5 should redesign unprompted twice.

## After the first playable

One zone at a time, Swamp to Volcano, each with its own ground rule, tested with the task 11 check. Mason's new animals enter through the task 2 import check.
