"""split.py KEEPFILE... : one step each, main thread, inclusive cost by regular expression, M instructions, calls"""
import os, re, sys
sys.path.insert(0, os.path.expanduser("~/kit/tools")); import cg
from concurrent.futures import ProcessPoolExecutor
def tree(path):
    p = cg.Profile(path); inc = {}
    for (f, g), c in p.edges.items():
        if f != g: inc[g] = inc.get(g, 0) + c
    calls = {}
    for (f, g), n in p.calls.items(): calls[g] = calls.get(g, 0) + n
    top = sorted(inc, key=lambda f: -inc[f])[:int(os.environ.get("TOP", 90))]
    out = [f"== {path} total {p.total/1e6:.3f}"] + [f"{inc[f]/1e6:8.3f} {p.self_cost[f]/1e6:8.3f} {calls.get(f,0):7} {f[0][:190]}" for f in top]
    out += ["-- exclusive"] + [f"{c/1e6:8.3f} {calls.get(f,0):7} {f[0][:190]}" for f, c in p.self_cost.most_common(int(os.environ.get("TOP", 90)) // 2)]
    return "\n".join(out)
if __name__ == "__main__":
    with ProcessPoolExecutor(4) as x: print("\n".join(x.map(tree, sys.argv[1:])))
