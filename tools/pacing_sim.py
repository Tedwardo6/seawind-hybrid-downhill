"""Pacing model for Hybrid Downhill. A planning estimate, not player data.

Usage: python3 tools/pacing_sim.py [--players 400] [--minutes 600]

The three BUILD values below are guesses until the ride benchmark
(plan/01-ride-tasks.md, task 6) replaces them with measured ones.
"""
import argparse
import math
import random
import statistics as st

ZONES = ["Backyard", "Farm", "Forest", "Swamp", "Desert", "Savanna",
         "Tar Pits", "Glacier", "Ocean Trench", "Volcano"]
ZONE_LEN = 1200

# From the benchmark once it exists.
BASE_MEDIAN = 620      # studs, a new player with a random hybrid
SPREAD = 0.42          # log spread between runs
SPEED = 75             # studs per second

# Tuning values the game would hold in Config.
COIN_PER_STUD = 0.10
ZONE_COIN_BONUS = 0.20   # extra coin rate per zone reached in the run
FIRST_ZONE_BONUS = 100   # times the zone number, once
UPGRADE_GAIN = 1.055     # distance per upgrade level
UPGRADE_COST = 60
UPGRADE_GROWTH = 1.27
MAX_LEVEL = 60           # three upgrades of 20 levels

RELAUNCH = 6             # seconds: crash, read the line, go again
EDIT = 35                # seconds in the editor
EDIT_EVERY = 3           # runs between edits


def play(rng, minutes, talent):
    t = runs = level = 0
    coins = 0.0
    best = 0.0
    reached = {0: 0.0}
    first_upgrade = None
    records = []
    while t < minutes * 60:
        skill = 1 + 0.35 * (1 - math.exp(-runs / 40))
        median = BASE_MEDIAN * talent * skill * UPGRADE_GAIN ** level
        d = min(rng.lognormvariate(math.log(median), SPREAD), ZONE_LEN * 10)
        t += d / SPEED + RELAUNCH + (EDIT if runs % EDIT_EVERY == 0 else 0)
        runs += 1
        zone = min(int(d // ZONE_LEN), 9)
        coins += d * COIN_PER_STUD * (1 + ZONE_COIN_BONUS * zone)
        for z in range(1, zone + 1):
            if z not in reached:
                reached[z] = t / 60
                coins += FIRST_ZONE_BONUS * z
        if d > best:
            best = d
            records.append(t / 60)
        while level < MAX_LEVEL:
            cost = UPGRADE_COST * UPGRADE_GROWTH ** level
            if coins < cost:
                break
            coins -= cost
            level += 1
            first_upgrade = first_upgrade or t / 60
    return reached, first_upgrade, records, runs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--players", type=int, default=400)
    ap.add_argument("--minutes", type=int, default=600)
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args()
    rng = random.Random(a.seed)
    out = [play(rng, a.minutes, rng.lognormvariate(0, 0.15)) for _ in range(a.players)]
    print("first upgrade, median minutes: %.1f" % st.median(o[1] for o in out))
    print("new personal bests in first 15 min, median: %d" %
          st.median(sum(r <= 15 for r in o[2]) for o in out))
    print("%-13s %7s %7s %7s %9s" % ("zone", "fast10%", "median", "slow10%", "reached"))
    for z in range(1, 10):
        ts = sorted(o[0].get(z, math.inf) for o in out)
        n = len(ts)
        got = sum(x < math.inf for x in ts) / n
        print("%-13s %7.0f %7.0f %7.0f %8.0f%%" %
              (ZONES[z], ts[n // 10], ts[n // 2], ts[9 * n // 10], got * 100))


if __name__ == "__main__":
    main()
