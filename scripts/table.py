"""table.py SCENE PKG... : mean of 240 steps, the 10 dearest steps of main (same steps on each side), p99 (third largest), max, M instructions of the main thread; main twice"""
import json, os, sys
R = os.path.expanduser("~/r/cg/")
def load(t):
    rows = {r["part"]: r["total"] / 1e6 for r in json.load(open(f"{R}{t}/frames.json"))}; return [rows[f + 31] for f in range(240)]
scene, *pk = sys.argv[1:]
base = load(f"main-{scene}"); top = sorted(range(240), key=lambda f: -base[f])[:10]
rest = [f for f in range(240) if f not in top]
print(f"\n{scene}, 10 dearest steps of main: {sorted(top)}\n\n| | mean 240 | 10 dearest | other 230 | p99 | max |\n|---|---|---|---|---|---|")
def row(t):
    s = load(t); o = sorted(s); return [sum(s) / 240, sum(s[f] for f in top) / 10, sum(s[f] for f in rest) / 230, o[237], o[-1]]
b = row(f"main-{scene}")
for n in ["main", "main again", *pk]:
    r = row({"main": f"main-{scene}", "main again": f"main-{scene}-RUN_2"}.get(n, f"{n}-{scene}"))
    print(f"| {n} | " + " | ".join(f"{v:.3f}" + ("" if n == "main" else f" ({(v / w - 1) * 100:+.2f} %)") for v, w in zip(r, b)) + " |")
