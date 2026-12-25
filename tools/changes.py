"""changes.py BASE.json OTHER.json... : M instructions of the main thread; the 10 dearest steps of BASE (change frames) and the step after each, p99 = third largest"""
import json, sys, statistics as st
def load(p):
    r = {x["part"]: x["total"] / 1e6 for x in json.load(open(p))}
    return [r[f + 31] for f in range(240)]
base = load(sys.argv[1]); top = sorted(sorted(range(240), key=lambda f: -base[f])[:10])
print("change steps", top)
print(f"{'':28}{'mean240':>9}{'median':>8}{'changes':>9}{'next':>8}{'chg+next':>9}{'p99':>8}{'max':>8} max at")
for p in sys.argv[1:]:
    s = load(p); o = sorted(s); c = st.mean(s[f] for f in top); n = st.mean(s[f + 1] for f in top if f < 239)
    print(f"{p.split('/')[-2]:28}{st.mean(s):9.3f}{st.median(s):8.3f}{c:9.3f}{n:8.3f}{c + n:9.3f}{o[-3]:8.2f}{o[-1]:8.2f} {s.index(o[-1])}")
for p in sys.argv[1:]:
    s = load(p); print(p.split("/")[-2], "changes", *[f"{s[f]:.2f}" for f in top]); print(" next", *[f"{s[f + 1]:.2f}" for f in top if f < 239])
