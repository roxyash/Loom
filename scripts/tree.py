"""tree.py KEEPFILE MIN_M : functions by inclusive cost (recursion left out), names demangled"""
import sys, os, subprocess
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
q = cg.Profile(sys.argv[1]); low = float(sys.argv[2]) * 1e6
import collections
inc = collections.Counter(q.self_cost)
for (a, b), c in q.edges.items():
    if a != b: inc[a] += c
rows = [(c, f) for f, c in inc.most_common() if c >= low]
names = subprocess.run(["/opt/swift/usr/bin/swift-demangle", "--simplified", "--compact"], input="\n".join(f[0] for _, f in rows), text=True, capture_output=True).stdout.split("\n")
print("total", q.total / 1e6)
for (c, f), n in zip(rows, names): print(f"{c/1e6:8.2f} self {q.self_cost[f]/1e6:7.2f}  {n[:150]}")
