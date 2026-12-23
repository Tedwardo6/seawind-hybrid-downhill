# What moves each metric

Read 2026-12-23 (UTC). Our aims are in `PROJECT.md`. Every effect below is a hypothesis until real players test it.

## What Roblox says today

- Home recommendations weigh these most: [play-through rate, first-play bounce, play days and playtime](https://create.roblox.com/docs/discovery.md). Next come days played with friends, qualified sessions, days with a purchase, and Robux per player.
- **Bounce** counts leaving in under 60 seconds and at 61 to 180 seconds. **Play days** are split into day 1, days 2 to 7 and days 8 to 28. **Playtime** stops counting at 60 minutes a day.
- Only players who came from Home recommendations count toward that ranking, and Roblox gives no target numbers.
- For day 1, Roblox points to a clear core loop, [fun within 5 minutes](https://create.roblox.com/docs/en-us/production/analytics/retention.md) and good performance. For day 7, it points to goals, variety and fair difficulty.
- In games using GameAnalytics in 2025, those with 13 to 18 minute sessions had a middle [D1 of 10.2% and D7 of 1.2%](https://www.gameanalytics.com/reports/2025-roblox-report). Our aims of 10% and 1% are about average for that group, not ambitious.

## First three minutes

| Time | Player | Guards against |
|---|---|---|
| 0 to 20 s | Lands with a silly hybrid on the ramp and one button | Leaving in the first minute |
| 20 to 40 s | First ride and a funny crash | |
| 40 to 60 s | Reads why, goes again | |
| 60 to 120 s | Gets one new part, swaps it, sees the ride change | Leaving at 1 to 3 minutes |
| 120 to 180 s | Beats their best, sees the Farm sign, buys a first upgrade | |

## Day 1 to day 7

| Day | Reason to come back |
|---|---|
| 1 | Leaves with a saved hybrid, a best distance and a named next zone in view |
| 2 | New daily hill, one borrowed part, fresh leaderboard |
| 3 to 4 | A new zone whose ground needs a different animal |
| 5 to 7 | More animals to collect, a friend's flag just ahead, a slot worth buying |

No login-streak rewards at first. They make people return for the reward, and the brief wants them to return for the game. Try them only if the daily hill doesn't work.

## Title, icon and thumbnail ideas

Titles are ideas to check for clashes. None is chosen.

1. **"Build a Hybrid and Crash!"** Icon: a hippo body on flamingo legs, mid-trip, eyes wide, snow and parts flying. Shows the animal and the accident.
2. **"Hybrid Downhill"** Thumbnail: the same hill twice. On the left a round pig-ball rolls far. On the right a long-legged giraffe mix tumbles. Shows that the body decides the ride.
3. **"How Far Can It Roll?"** Thumbnail: four friends' ridiculous hybrids racing down together, distance flags behind them. Shows playing together.

Test 1 first. Hybrids already earn a 4.08% play-through rate for us, and it puts them at the front.

## How we would know

| Feature | Metric | Signal |
|---|---|---|
| Ready-made first hybrid | Bounce under 60 s | More first launches within 20 s |
| Free part after run two | Bounce at 61 to 180 s | More players reach "Launch after change" |
| Fast relaunch | Playtime | Launches per session, seconds to next launch |
| Zones | Day 7 | Share reaching a new zone on a later day |
| Daily hill | Day 2, play days | Share of returning players who start it |
| Friend flags | Days played with friends | Return rate with and without a friend |

The funnel itself is task 17 in the [build plan](../plan/03-return-and-release-tasks.md). Limits: [10 funnels, 100 steps each, 3 custom fields, 120 + 20 per player events a minute](https://create.roblox.com/docs/production/analytics/event-types).
