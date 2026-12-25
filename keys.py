"""keys.py TOOLS FOLDER : mean over the 24 key steps (keep-31, keep-41, ...), M instructions, of functions by inclusive cost of entries from outside, and self cost by owner"""
import sys; sys.path.insert(0, sys.argv[1]); import cg, os, re, collections, subprocess, glob
ps = [cg.Profile(f"{sys.argv[2]}/keep-{31 + f}") for f in range(0, 240, 10)]
inc, own, total = collections.Counter(), collections.Counter(), 0
strip = lambda n: re.sub(r"'\d+$", "", n)
for p in ps:
    total += p.total
    outer = collections.Counter()
    for (a, b), c in p.edges.items():
        if strip(a[0]) != strip(b[0]) and "'" not in b[0]: outer[strip(b[0])] += c
    inc.update(outer)
    for f, c in p.self_cost.items(): own[strip(f[0])] += c
n = len(ps); print("key steps", n, "mean", round(total / n / 1e6, 3))
def show(c, k):
    top = c.most_common(k); names = subprocess.run(["swift-demangle", "--simplified"], input="\n".join(x for x, _ in top), capture_output=True, text=True).stdout.split("\n")
    for (f, v), name in zip(top, names):
        if not re.search(r"gpui::(app|element|window|style)|calloop|closure #\d", name): print(f"{v / n / 1e6:8.3f} {name[:150]}")
print("== inclusive (entries, recursion counted once)"); show(inc, 230)
print("== self"); show(own, 40)
