# funcs.py KEPT_A KEPT_B [N] : self cost by function of two kept parts, largest differences
import os, sys, subprocess; sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
a, b = cg.Profile(sys.argv[1]), cg.Profile(sys.argv[2]); n = int(sys.argv[3]) if sys.argv[3:] else 14
def by(p):
    o = {}
    for (f, ob), c in p.self_cost.items(): o[f] = o.get(f, 0) + c
    return o
x, y = by(a), by(b); print("total", a.total, b.total, b.total - a.total)
names = sorted(set(x) | set(y), key=lambda f: -abs(y.get(f, 0) - x.get(f, 0)))[:n]
d = subprocess.run(["/opt/swift/usr/bin/swift-demangle", "--compact", "--simplified"], input="\n".join(f.split("'")[0] for f in names), capture_output=True, text=True).stdout.splitlines()
for f, q in zip(names, d): print(f"{y.get(f, 0) - x.get(f, 0):+8d} {x.get(f, 0):8d} {y.get(f, 0):8d} {q[:150]}")
