# Status

**2026-12-23:** The whole loop plays in LAB (place 140508645952423, saved as version 38). Nothing is published and MAIN was not touched. Handbook read at commit 4812551.

## Try it

Open LAB in Studio and press Play. Coins, unlocks, upgrades, the daily hill and the shop window are **on in Studio only**, through five Workspace attributes: `HD_Coins`, `HD_Unlocks`, `HD_Upgrades`, `HD_Daily`, `HD_Shop`. `Config.Features` is still false for all five, so outside Studio they are off until Ted says so. Remove an attribute to see the game without it.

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

- A model says a typical player finishes the hill in about 9 minutes.
- Horns are the strongest part by some way, and Toughness the best upgrade by a lot.
- Launch and Repair barely show before level 10.

## For Ted to decide

1. Is it fun?
2. Controls A (steer only) or B (steer and one button). B is the default.
3. Which of the five features go on.
4. Sounds for rolling and sliding. The slots are silent.
5. Products and prices, whenever you want them.
6. Server Authority (Roblox's own cheat protection) needs a place setting only you should change.

## About `src/`

A copy of the scripts in LAB, exported by hand. Studio is where they run. Three collision groups (HDHybrid, HDRam, HDBreak) and `Players.CharacterAutoLoads = false` are set in the place itself.
The old game's scripts in LAB are parked in `ServerStorage` and were not changed. `Editor` and `LookEditor` are copies made from there.
