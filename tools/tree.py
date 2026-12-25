"""tree.py PART PATTERN [MIN_K [DEPTH]] : call tree below the functions that match, inclusive K, calls"""
import sys, re
sys.path[:0] = ["/root/kit/tools"]
import cg
p = cg.Profile(sys.argv[1]); least = float(sys.argv[3]) if len(sys.argv) > 3 else 40; deep = int(sys.argv[4]) if len(sys.argv) > 4 else 8
def short(n): return re.sub(r"33_[0-9A-F]{32}LL", "", n)[:130]
seen = set()
def down(f, d):
    if d > deep or f in seen: return
    seen.add(f)
    print("  " * d + f"self {p.self_cost[f] / 1e3:.1f}")
    for b, c in sorted(p.callees[f], key=lambda x: -x[1]):
        if c / 1e3 >= least: print("  " * d + f"{c / 1e3:9.1f} x{p.calls[f, b]} {short(b[0])}"); down(b, d + 1)
for f in sorted({f for f in p.callees if re.search(sys.argv[2], f[0])}, key=lambda f: f[0]):
    print(short(f[0])); down(f, 1)
