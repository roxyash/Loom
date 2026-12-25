"""kinds.py FRAMES.json... : search-typing, M instructions of the main thread per step by kind of step; the first file is the base
key f%10==0, wheel f%60 in 41...49 and 51, after the wheel f%60 in 52...59, others the rest"""
import json, statistics as st, sys
def kind(f):
    if f % 10 == 0: return "key"
    if 41 <= f % 60 <= 51: return "wheel"
    return "after" if f % 60 >= 52 else "other"
names = ["key", "wheel", "after", "other"]
print("| run | mean 240 | against first | key 24 | wheel 40 | after 32 | others 144 | median | p99 | max |\n|" + "---|" * 10)
base = None
for path in sys.argv[1:]:
    rows = {r["part"]: r["total"] / 1e6 for r in json.load(open(path))}
    if any(f + 31 not in rows for f in range(240)): print("| missing parts", path); continue
    t = [rows[f + 31] for f in range(240)]; o = sorted(t); mean = st.mean(t); base = base or mean
    by = [st.mean(x for f, x in enumerate(t) if kind(f) == k) for k in names]
    print(f"| {path.split('/')[-2]} | {mean:.3f} | {100 * (mean / base - 1):+.2f} % | " + " | ".join(f"{x:.2f}" for x in by) + f" | {st.median(t):.2f} | {o[237]:.2f} | {o[-1]:.2f} |")
