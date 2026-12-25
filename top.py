"""top.py TOOLS KEEP_FILE [N] : inclusive cost of the N dearest functions of one step, M instructions, then self cost"""
import sys; sys.path.insert(0, sys.argv[1]); import cg, collections, subprocess
p = cg.Profile(sys.argv[2]); n = int(sys.argv[3]) if len(sys.argv) > 3 else 60
inc = collections.Counter()
for (a, b), c in p.edges.items():
    if a != b: inc[b] += c
def show(rows):
    names = subprocess.run(["swift-demangle", "--simplified"], input="\n".join(f[0] for f, _ in rows), capture_output=True, text=True).stdout.split("\n")
    for (f, c), name in zip(rows, names): print(f"{c/1e6:8.3f}  {name[:170]}")
print("total", p.total / 1e6); print("inclusive"); show(inc.most_common(n)); print("self"); show(p.self_cost.most_common(n // 2))
