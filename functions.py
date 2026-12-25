"""functions.py MAINPART OTHERPART [N] : largest differences of one step per function, exclusive and inclusive, K instructions"""
import os, sys, collections
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
a, b = cg.Profile(sys.argv[1]), cg.Profile(sys.argv[2]); n = int(sys.argv[3]) if len(sys.argv) > 3 else 12
def own(p):
    c = collections.Counter()
    for f, cost in p.self_cost.items(): c[f[0]] += cost
    return c
x, y = own(a), own(b); print(f"total {a.total/1e6:.3f} {b.total/1e6:.3f} difference {(b.total-a.total)/1e3:.1f} K")
for f in sorted(set(x) | set(y), key=lambda f: -abs(y[f] - x[f]))[:n]: print(f"{(y[f]-x[f])/1e3:9.1f} {x[f]/1e3:9.1f} {y[f]/1e3:9.1f}  {f[:150]}")
def inc(p):
    c = collections.Counter()
    for (f, g), cost in p.edges.items():
        if f != g: c[g[0]] += cost
    return c
x, y = inc(a), inc(b); print("inclusive")
for f in sorted(set(x) | set(y), key=lambda f: -abs(y[f] - x[f]))[:n * 2]: print(f"{(y[f]-x[f])/1e3:9.1f} {x[f]/1e3:9.1f} {y[f]/1e3:9.1f}  {f[:150]}")
