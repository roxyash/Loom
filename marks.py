"""marks.py FRAMES.json : inclusive cost (M) of the marked functions, mean by kind of step"""
import sys, json, collections
from steps import kind
rows = {r["part"]: r for r in json.load(open(sys.argv[1]))}
sums = collections.defaultdict(collections.Counter); n = collections.Counter()
for f in range(240):
    for k in (kind(f), "all"):
        n[k] += 1
        for name, c in rows[f + 31].items():
            if name != "part": sums[k][name] += c
print(f"{'':18}" + "".join(f"{k + ' ' + str(n[k]):>16}" for k in n))
for name, _ in sums["all"].most_common(): print(f"{name:18}" + "".join(f"{sums[k][name] / n[k] / 1e6:16.3f}" for k in n))
