# Brief for Ted: Hybrid Downhill

**2026-12-23.** The whole loop plays in LAB. Bots have tested it, no person has. Nothing here is approved, published or for sale.

## Try it

Open LAB in Studio and press Play. Coins, unlocks, upgrades, the daily hill and the shop window are on in Studio only. To judge the bare ride first, remove the Workspace attributes `HD_Coins`, `HD_Unlocks`, `HD_Upgrades`, `HD_Daily` and `HD_Shop`. For a phone you would have to publish LAB privately yourself, and it would show only the bare ride.

## The loop

Build, launch, crash, read one line about why, then go again or change one part. A hybrid is never lost.

- **Day 2:** a new daily hill with one borrowed part. Upgrades don't count there.
- **Day 7:** more parts, new zones later, and other players' flags to pass.
- **Money, all switched off:** 3 free slots, two more for coins, three more for 75 Robux. First purchase is a 49 Robux trail set. Party Launch is 39. Nothing random is sold.

## What the research changed

1. **Crash Down a Hill is the game to beat.** It is about a month old, and trackers put its peak between 28.8K and 49.5K. It already does "go down, crash, earn, go farther". Our difference has to be the animal.
2. **Going farther needs permanent upgrades**, because no part should be simply stronger.
3. **Building games held players longer.** Two build-and-test games average 18.6 and 21.3 minutes. Two crash games average 12.6 and 15.1.
4. **Each zone needs its own ground**, so a new animal is worth trying.

## What the bots found

300 random hybrids on each hill, with a simulated clumsy driver.

| | Normal hill | Harder Forest |
|---|---|---|
| Middle ride | 2,592 studs, 26 seconds | 2,591 studs, 25 seconds |
| Reached the end | 13 | 7 |
| Exploded | 0 | 0 |
| Time for a middle player to first reach the end (estimate) | 12 minutes | 17 minutes |

- **The right animal wins** 70 to 74% of rides against one that doesn't fit the gate. It goes 17 to 27% farther. We wanted 40%.
- **The best animals differ by zone**, most between Farm and Forest.
- **Horns are too strong.** 26 of the 30 longest rides had a head extra, against about half of all rides.
- **Only Toughness is worth buying early:** +31% distance at level 3, +117% at level 20. Launch helps only at level 20 (+16%). Repair shows no proven gain.
- **Not tested:** a real person, a real phone, real saves, network use, sound by ear.

[Full review](research/ride-review-3.md).

## The strongest reason not to build this

A close rival is new and growing, and this kind of game fades quickly. Build a Car to Go Far lost more than half its weekly peak within a month. If building the animal doesn't make people redesign on their own, we are a late copy. The five-person test answers that cheaply.

## Five questions

1. **Is the ride fun?** *If you don't relaunch at least five times without thinking about it, fix the ride before anything else.*
2. **Controls A (steer only) or B (steer and one button)?** *B, because the button gives each animal its own move. Check it with one thumb.*
3. **Normal or harder Forest?** Tick `HD_HardForest` on Workspace. It starts at about 4,800 studs. *Harder, if it feels tense and not unfair. On the normal hill the last stretch is easier than the one before.*
4. **Three upgrades, or one?** *One, called Toughness, with an extra hit every 5 levels.* Today two of the three buttons take coins and give nothing you can feel. The model gives about 13 minutes to the end on the normal hill and 21 on the harder one, with the first extra hit after 4. The other choice is to keep three and make Launch and Repair do something you can see.
5. **What comes after the finish?** *A second hill with new obstacles. Nothing is built for it yet.*

**Chosen for now, easy to change:** hybrids pass through each other, your avatar doesn't ride along, and rolling and sliding are silent until you pick sounds.
