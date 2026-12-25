"""split.py OLD NEW [N] : callgrind parts of two packages, self cost and calls by function, the N largest differences"""
import sys, os; sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg, collections, subprocess
a, b = (cg.Profile(p) for p in sys.argv[1:3]); n = int(sys.argv[3]) if len(sys.argv) > 3 else 40
def flat(p):
    s, i, c = collections.Counter(), collections.Counter(), collections.Counter()
    for f, v in p.self_cost.items(): s[f[0]] += v
    for (x, y), v in p.edges.items():
        if x is not None and x[0] != y[0]: i[y[0]] += v
    for (x, y), v in p.calls.items(): c[y[0]] += v
    return s, i, c
(sa, ia, ca), (sb, ib, cb) = flat(a), flat(b); print("total", a.total, b.total, b.total - a.total)
for title, x, y in (("self", sa, sb), ("inclusive, recursion counted twice", ia, ib)):
    keys = sorted(set(x) | set(y), key=lambda k: -abs(y[k] - x[k]))[:n]
    names = subprocess.run(["/opt/swift/usr/bin/swift-demangle", "--simplified", "--compact"], input="\n".join(k.split("'")[0] for k in keys), capture_output=True, text=True).stdout.split("\n")
    print(f"== {title}: difference, old, new (thousand), calls old, new")
    for k, t in zip(keys, names): print(f"{(y[k] - x[k]) / 1e3:9.1f} {x[k] / 1e3:9.1f} {y[k] / 1e3:9.1f} {ca[k]:7} {cb[k]:7}  {t[:170]}")
