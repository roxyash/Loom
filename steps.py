"""steps.py MAIN AGAIN OTHER : folders of $R/cg; M instructions of all 240 steps, the 10 dearest steps of MAIN, p99, max, and where OTHER is dearer"""
import json, sys, statistics as st
def load(p):
    rows = {r["part"]: r["total"] / 1e6 for r in json.load(open(f"{p}/frames.json"))}
    return [rows[f + 31] for f in range(240)]
a, b, c = map(load, sys.argv[1:4]); top = sorted(sorted(range(240), key=lambda f: -a[f])[:10])
for name, t in zip(("main", "main+", "other"), (a, b, c)):
    o = sorted(t); print(f"{name:6} mean {st.mean(t):.3f}  change frames {st.mean(t[f] for f in top):.3f}  p99 {o[237]:.2f}  max {o[-1]:.2f}")
print("change frames", top); print(" main ", [round(a[f], 1) for f in top]); print(" other", [round(c[f], 1) for f in top])
print("largest single step difference main+ against main", round(max(abs(x - y) for x, y in zip(a, b)), 3))
d = sorted(range(240), key=lambda f: a[f] - c[f])[:8]; print("steps where other is dearest against main", [(f, round(c[f] - a[f], 2)) for f in d])
