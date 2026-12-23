"""Pacing model for Hybrid Downhill's first three zones. An estimate, not player data.

Usage: python3 tools/pacing_sim_v3.py [--growth 1.3] [--per-hit 3] [--first 60]

MEASURED (benchmark round 4, 2026-12-23, 100 rides a level, simulated clumsy driver):
  middle ride 2,221 studs at level 0; each extra hit adds about 600 studs,
  Launch about 30 and Repair about 18 studs a level; log spread 0.70.
GUESSED: practice, and that the player buys the lowest upgrade first.
"""
import argparse
import math
import random
import statistics as st

HILL = 7000
ZONES = [("Farm", HILL / 3), ("Forest", 2 * HILL / 3), ("End of hill", HILL)]
BASE = 2221              # measured
PER_HIT = 600            # measured
SPREAD = 0.70            # measured
SPEED = 101              # measured
PRACTICE = 0.35          # guess: distance gained with experience
LAUNCH_LEVEL = 30        # measured
REPAIR_LEVEL = 18        # measured
MAX_LEVEL = 20

COIN_PER_STUD = 0.03
ZONE_COIN_BONUS = 0.20
FIRST_ZONE_BONUS = 100

RELAUNCH = 6             # seconds
EDIT = 35                # seconds, every third run
EDIT_EVERY = 3


def play(rng, a):
    t = runs = 0
    coins = 0.0
    level = {"tough": 0, "launch": 0, "repair": 0}
    talent = rng.lognormvariate(0, 0.15)
    reached, first, extra_hit = {}, None, None
    while t < a.minutes * 60 and len(reached) < len(ZONES):
        median = ((BASE + PER_HIT * (level["tough"] // a.per_hit) + LAUNCH_LEVEL * level["launch"] + REPAIR_LEVEL * level["repair"])
                  * talent * (1 + PRACTICE * (1 - math.exp(-runs / 40))))
        d = min(rng.lognormvariate(math.log(median), SPREAD), HILL)
        t += d / SPEED + RELAUNCH + (EDIT if runs % EDIT_EVERY == 0 else 0)
        runs += 1
        zone = sum(d >= z for _, z in ZONES[:2])
        coins += d * COIN_PER_STUD * (1 + ZONE_COIN_BONUS * zone)
        for i, (name, at) in enumerate(ZONES):
            if d >= at and name not in reached:
                reached[name] = t / 60
                if i < 2:
                    coins += FIRST_ZONE_BONUS * (i + 2)
        while True:
            open_ = [k for k in level if level[k] < MAX_LEVEL]
            cost = a.first * a.growth ** sum(level.values())
            if not open_ or coins < cost:
                break
            coins -= cost
            level[min(open_, key=lambda k: level[k])] += 1
            first = first or t / 60
            if level["tough"] == a.per_hit and not extra_hit:
                extra_hit = t / 60
    return reached, first, extra_hit


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--players", type=int, default=400)
    ap.add_argument("--minutes", type=int, default=600)
    ap.add_argument("--growth", type=float, default=1.30)
    ap.add_argument("--per-hit", type=int, default=3)
    ap.add_argument("--first", type=float, default=60)
    a = ap.parse_args()
    rng = random.Random(1)
    out = [play(rng, a) for _ in range(a.players)]
    inf = math.inf

    def show(name, v):
        v = sorted(x if x else inf for x in v)
        n = len(v)
        print("%-16s fast10%% %5.0f  median %5.0f  slow10%% %5.0f min" %
              (name, v[n // 10], v[n // 2], v[9 * n // 10]))

    show("First upgrade", [o[1] for o in out])
    show("First extra hit", [o[2] for o in out])
    for name, _ in ZONES:
        show(name, [o[0].get(name) for o in out])


if __name__ == "__main__":
    main()
