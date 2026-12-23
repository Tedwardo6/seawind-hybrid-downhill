"""How long the three-zone hill lasts. An estimate, not player data.

Usage: python3 tools/pacing_sim.py ride-benchmark.csv [--forest 2] [--farm 1] [--good]

Replays the MEASURED hits per stud of the ride benchmark, stretch by stretch, instead of drawing a distance from a curve.
GUESSED: practice, how much animals differ, how often a hit heals (both fitted to the measured spread), and what players buy.
--forest / --farm: how many times more hits that stretch has. --good: keeps the better animal and buys Toughness first.
"""
import argparse
import csv
import math
import random

HILL, STRETCH, STEP = 7210, 200, 20
SPEED = 100              # measured, studs a second
FATAL = 25 / 1102        # measured: hits that end a ride at once
HEAL = 0.0003            # fitted, per stud while a hit is missing
ANIMALS = 6              # fitted: lower means animals differ more
PRACTICE = 0.35          # guess
START_HITS, PER_HIT, MAX_LEVEL = 2, 3, 20
RELAUNCH, EDIT, EDIT_EVERY = 6, 35, 3  # seconds, seconds, runs


def load(path):
    n = HILL // STRETCH + 1
    hits, seen, dists = [0] * n, [0.0] * n, []
    for r in csv.reader(open(path)):
        if r[0] == "id":
            continue
        d = float(r[3])
        dists.append(d)
        for i in range(n):
            seen[i] += max(0, min(d, (i + 1) * STRETCH) - i * STRETCH)
        for h in filter(None, r[17].split(";")):
            hits[min(int(float(h.split(":")[0]) // STRETCH), n - 1)] += 1
    far = 2 * HILL // 3 // STRETCH  # few rides get this far, so the last stretch uses one average
    rate = sum(hits[far:]) / sum(seen[far:])
    return [hits[i] / seen[i] if i < far else rate for i in range(n)], sorted(dists)


def ride(rng, rate, hp, risk, a, shield=0, repair=0):
    full, s, clean = hp, 0, 0
    while s < HILL:
        p = rate[s // STRETCH] * risk * STEP * (a.forest if s > HILL * 2 / 3 else a.farm if s > HILL / 3 else 1)
        if rng.random() < p:
            clean = s
            if s >= shield:
                hp -= 1
                if hp <= 0 or rng.random() < FATAL:
                    return s
        if hp < full and (rng.random() < HEAL * STEP or (repair and s - clean >= repair)):
            hp, clean = hp + 1, s
        s += STEP
    return HILL


def play(rng, rate, a):
    t, runs, coins = 0, 0, 0
    level, got = {"tough": 0, "launch": 0, "repair": 0}, {}
    talent = rng.lognormvariate(0, 0.15)
    animal = 1
    while t < a.minutes * 60 and len(got) < 3:
        edit = runs % EDIT_EVERY == 0
        if edit:
            new = rng.gammavariate(ANIMALS, 1 / ANIMALS)
            animal = min(new, animal) if a.good and rng.random() < 0.7 else new
        skill = talent * (1 + PRACTICE * (1 - math.exp(-runs / 40)))
        d = ride(rng, rate, START_HITS + level["tough"] // PER_HIT, animal / skill, a, 45 * level["launch"],
                 1500 - 45 * (level["repair"] - 1) if level["repair"] else 0)
        t += d / SPEED + RELAUNCH + (EDIT if edit else 0)
        runs += 1
        coins += d * 0.03 * (1 + 0.2 * min(2, d * 3 // HILL))
        for i, name in enumerate(("Farm", "Forest", "End of hill")):
            if d >= HILL * (i + 1) / 3 and name not in got:
                got[name] = t / 60
                coins += 100 * (i + 2) if i < 2 else 0
        while min(level.values()) < MAX_LEVEL and coins >= 60 * 1.3 ** sum(level.values()):
            coins -= 60 * 1.3 ** sum(level.values())
            level["tough" if a.good and level["tough"] < MAX_LEVEL else min(level, key=level.get)] += 1
    return got


def pct(v):
    v = sorted(v)
    return [v[int(len(v) * q)] for q in (.1, .5, .9)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("csv")
    ap.add_argument("--farm", type=float, default=1)
    ap.add_argument("--forest", type=float, default=1)
    ap.add_argument("--good", action="store_true")
    ap.add_argument("--players", type=int, default=1000)
    ap.add_argument("--minutes", type=int, default=600)
    a = ap.parse_args()
    rate, dists = load(a.csv)
    rng = random.Random(5)
    plain = argparse.Namespace(farm=1, forest=1)
    sim = [ride(rng, rate, 3, rng.gammavariate(ANIMALS, 1 / ANIMALS), plain) for _ in range(4000)]
    print("check, distance 10/50/90%%: benchmark %s, model %s" % ([int(x) for x in pct(dists)], pct(sim)))
    out = [play(rng, rate, a) for _ in range(a.players)]
    for name in ("Farm", "Forest", "End of hill"):
        print("%-12s fast10%% %4.0f  median %4.0f  slow10%% %4.0f min" % (name, *pct([o.get(name, math.inf) for o in out])))


if __name__ == "__main__":
    main()
