"""split.py KEEPFILE... : one table per step, M instructions. Inclusive cost of each phase without the phases inside it, by the owner of each function"""
import sys, re, os, subprocess
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
PHASES = [(n, re.compile(r)) for n, r in [l.rstrip("\n").split("\t") for l in open(os.path.expanduser("~/kit/phases.txt")) if "\t" in l]]
NAMES = {}
def names_of(q):
    new = sorted({f[0] for f in set(q.self_cost) | {f for e in q.edges for f in e}} - set(NAMES))
    out = subprocess.run(["/opt/swift/usr/bin/swift-demangle", "--simplified", "--compact"], input="\n".join(new), text=True, capture_output=True).stdout.split("\n")
    NAMES.update(zip(new, out))
def owner(name, obj):
    n0 = NAMES[name]
    for n, r in PHASES:
        if r.search(n0): return n
cols = []
for p in sys.argv[1:]:
    q = cg.Profile(p); names_of(q); s = q.spread(owner); cols.append((os.path.basename(p), q.total, s))
names = [n for i, (n, _) in enumerate(PHASES) if n not in [m for m, _ in PHASES[:i]]]
rest = {k for _, _, s in cols for k in s} - set(names)
print(f"{'':44}" + "".join(f"{c[0]:>10}" for c in cols))
for n in names + sorted(map(str, rest)):
    if any(s.get(n, 0) > 5e3 for _, _, s in cols): print(f"{n:44}" + "".join(f"{s.get(n,0)/1e6:10.2f}" for _, _, s in cols))
print(f"{'sum':44}" + "".join(f"{t/1e6:10.2f}" for _, t, _ in cols))
