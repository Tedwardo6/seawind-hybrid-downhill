# Status

**2026-12-23:** The whole loop plays in LAB (place 140508645952423, saved as version 45). Nothing is published and MAIN was not touched. Handbook read at commit 4812551.

## Try it

Open LAB in Studio and press Play. Coins, unlocks, upgrades, the daily hill and the shop window are **on in Studio only**, through five Workspace attributes: `HD_Coins`, `HD_Unlocks`, `HD_Upgrades`, `HD_Daily`, `HD_Shop`. `Config.Features` is still false for all five, so outside Studio they are off until Ted says so. Remove an attribute to see the game without it.

**A harder Forest:** stop Play, click Workspace, tick the attribute `HD_HardForest`, press Play. Untick it for the normal hill. It also applies to the daily hill. It starts at about 4,800 studs, so you need a long ride to see it.

## Works

- Ramp, launch, steer, one button, lose parts, crash, go again. Three zones on a 7,000-stud hill.
- The editor from Build a Hybrid with three saved hybrids. Parts you don't have show as dark shapes.
- A first new part after run two. Coins, three upgrades (launch, toughness, repair).
- A daily hill, the same for everyone, with a top list. Upgrades are off there.
- Other players on the hill, and a flag where each one's best ended.
- Saving with one owner at a time. If loading fails you can still play and nothing is written.
- Shop window says "Coming soon". There are no product ids anywhere.

## How it was tested

- Two and eight real Studio clients at once: no errors, nothing left behind when one leaves mid-ride. The eight ran at about 14 frames a second because one PC ran them all, so this says nothing about speed on a phone.
- After the third review: a player leaving during a slow load no longer risks an error, rides under 500 studs give no part, a daily score can never go down, UPGRADES shows after a crash when you can afford one. Each was tested.
- 30 random animals dropped at once from 40 studs: none broke, none passed through the hill. One went over the side rail. 20 round animals roll freely until they meet a rock.
- Midnight on the daily hill, by moving the date in Studio: a ride over midnight counts for the old day, and idle players are moved to the new hill.
- Controller menus: always a chosen button. Checked by a test switch and arrow keys, not with a controller.
- After the fourth review: the upgrade window stays open after a purchase, a controller stays on the button it was on, a player who reaches the Farm on the first ride gets its two parts after the second, and parts the editor cannot show can never be won.
- Every button tapped ten times fast. This found one bug, now fixed: a double tap on DONE also switched the controls. A tap on the action button in the half second after a crash no longer opens the editor.
- Two bots on one server for 31 minutes, 42 rides by one and at least 28 by the other, buying upgrades and swapping parts: no errors, no growth in objects or server memory. The planned 50 rides each did not fit in the time.
- All 366 parts built and measured: none fails. The extra heads of cerberus and hydra have no weight and no effect.
- 300 part swaps through the editor on the final code but for one size setting: none failed.
- Cheats from a real client (teleport, hops, flying, broken numbers, five finishes, 50 relaunches, bad calls): no change to best score or coins.
- 100 upgrade purchases at once never overspent.
- Purchases with fake receipts: paid once, and a failed save is not confirmed and pays later, once.
- Saving on a fake data store.
- Screens at 667x375, 844x390, 1024x768 and 1920x1080 in the device simulator. On the smallest phone every button is at least 44 pixels.
- Event order from joining to the first upgrade, in Studio only.
- Ride: `research/ride-benchmark.md`.

## Not tested

- A real phone, a finger, a gamepad, sound by ear. Real data stores, real purchases, the analytics dashboard.
- Network use: the Studio test showed zero, which can't be right.
- **Whether it is fun. Ted decides.**

## Weak spots

- A model says a typical player finishes the hill in about 12 minutes, or 17 with the harder Forest.
- On the normal hill the Forest is easier than the Farm. The harder one has about twice the hits, still under the 3 to 4 per 1,000 studs we aimed for. On screen its gates and lanes are easy to read.
- Horns are the strongest part by some way, and Toughness the best upgrade by a lot.
- Launch shows no gain before level 20, and Repair no proven gain at any level.

- One lucky hybrid can beat the whole hill early: a bot finished on ride 10, after about 7 minutes with 5 upgrades, and then on the next four rides too. The other bot, with other parts and Toughness only, first finished on ride 24, after about 19 minutes.

## First session, two bots

Minutes, with 6 seconds added for each relaunch and 35 for each edit (guesses). Two players only, so a rough picture.

| | Buys evenly | Toughness only |
|---|---|---|
| First new part | 0.4 | 0.5 |
| First upgrade | 0.8 | 0.8 |
| Farm | 2.6 | 7.9 |
| First extra hit | 8.4 | 3.5 |
| Forest | 7.0 | 9.7 |
| End of the hill | 7.0 | 19.3 |

## For Ted to decide

1. Is it fun?
2. Controls A (steer only) or B (steer and one button). B is the default.
3. Normal or harder Forest.
4. Which of the five features go on.
5. Sounds for rolling and sliding. The slots are silent.
6. Products and prices, whenever you want them.
7. Server Authority (Roblox's own cheat protection) needs a place setting only you should change.

## About `src/`

A copy of the scripts in LAB, exported by hand. Studio is where they run. Three collision groups (HDHybrid, HDRam, HDBreak) and `Players.CharacterAutoLoads = false` are set in the place itself.
The old game's scripts in LAB are parked in `ServerStorage` and were not changed. `Editor` and `LookEditor` are copies made from there.
