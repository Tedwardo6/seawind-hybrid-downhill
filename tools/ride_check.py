"""Does the animal's design explain how far it goes?

Usage: python3 tools/ride_check.py path/to/ride-benchmark.csv
For each slot, compares the share of distance rank explained by which animal
supplied the part with the share the same grouping explains by pure chance.
Also shows how far rides would go if they ended on the 1st, 2nd... hit.
"""
import collections
import random
import statistics as st
import sys

SLOTS = ["head", "body", "legs", "tail", "headAcc", "backAcc"]
rows = [l.strip().split(",") for l in open(sys.argv[1])][1:]
dist = [int(r[3]) for r in rows]
secs = [float(r[4]) for r in rows]
design = [r[16].split("|") for r in rows]
hits = [[int(x.split(":")[0]) for x in r[17].split(";") if x] for r in rows]


def ranks(v):
    first, count = {}, collections.Counter(v)
    for i, x in enumerate(sorted(v)):
        first.setdefault(x, i)
    return [first[x] + (count[x] - 1) / 2 for x in v]


def share(slot, y):
    groups = collections.defaultdict(list)
    for d, v in zip(design, y):
        groups[d[slot]].append(v)
    mean = st.mean(y)
    between = sum(len(g) * (st.mean(g) - mean) ** 2 for g in groups.values())
    return between / sum((v - mean) ** 2 for v in y)


def at(v, q):
    return sorted(v)[min(len(v) - 1, int(len(v) * q))]


print("rides %d, distance 10/50/90%%: %d / %d / %d, speed %.0f studs/s" %
      (len(rows), at(dist, .1), at(dist, .5), at(dist, .9), sum(dist) / sum(secs)))
rng = random.Random(1)
y = ranks(dist)
for i, name in enumerate(SLOTS):
    real, chance = share(i, y), []
    for _ in range(500):
        z = y[:]
        rng.shuffle(z)
        chance.append(share(i, z))
    p = sum(c >= real for c in chance) / 500
    print("%-8s explains %.2f, chance alone %.2f, p = %.3f" % (name, real, st.mean(chance), p))
for k in range(1, 5):
    d = [min(a, h[k - 1]) if len(h) >= k else a for a, h in zip(dist, hits)]
    print("ending on hit %d: 10/50/90%% = %d / %d / %d" % (k, at(d, .1), at(d, .5), at(d, .9)))
