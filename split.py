"""split.py TOOLS FOLDER KIND : mean over all kept steps of KIND (key, wheel, after, other), inclusive cost of entries from outside, self cost, calls"""
import sys, os, re, collections, subprocess; sys.path.insert(0, sys.argv[1]); import cg
from concurrent.futures import ProcessPoolExecutor
def kind(f): return "key" if f % 10 == 0 else "wheel" if 41 <= f % 60 <= 51 else "after" if f % 60 >= 52 else "other"
strip = lambda n: re.sub(r"'\d+$", "", n)
def one(path):
    p = cg.Profile(path); inc, own, calls = collections.Counter(), collections.Counter(), collections.Counter()
    for (a, b), c in p.edges.items():
        if strip(a[0]) != strip(b[0]) and "'" not in b[0]: inc[strip(b[0])] += c
    for (a, b), c in p.calls.items(): calls[strip(b[0])] += c
    for f, c in p.self_cost.items(): own[strip(f[0])] += c
    return p.total, inc, own, calls
if __name__ == "__main__":
    fs = [f for f in range(240) if kind(f) == sys.argv[3] and os.path.exists(f"{sys.argv[2]}/keep-{31 + f}")]
    total, inc, own, calls = 0, collections.Counter(), collections.Counter(), collections.Counter()
    with ProcessPoolExecutor(4) as pool:
        for t, i, o, c in pool.map(one, [f"{sys.argv[2]}/keep-{31 + f}" for f in fs]): total += t; inc += i; own += o; calls += c
    n = len(fs); print(sys.argv[3], "steps", n, "mean", round(total / n / 1e6, 3))
    def show(c, k):
        top = c.most_common(k); names = subprocess.run(["swift-demangle", "--simplified"], input="\n".join(x for x, _ in top), capture_output=True, text=True).stdout.split("\n")
        for (f, v), name in zip(top, names): print(f"{v / n / 1e6:8.3f} {calls[f] / n:9.1f} {name[:150]}")
    print("== inclusive M, calls"); show(inc, 260)
    print("== self M, calls"); show(own, 60)
