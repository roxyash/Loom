"""clean-table.py FRAMES.json... : main thread, M instructions per step of the 240 steps (step f = part f + 31); painted = Swift painted, moved = shown without Swift"""
import sys, json, statistics as st
print(f"{'':40} {'mean240':>8} {'median':>7} {'p95':>7} {'p99':>7} {'max':>7} {'painted':>7} {'mean':>7} {'moved':>6} {'mean':>7} {'still':>5} {'mean':>6}")
for path in sys.argv[1:]:
    rows = {r["part"]: r for r in json.load(open(path))}
    s = [rows.get(f + 31) for f in range(240)]; name = path.split("/")[-2]
    if None in s: print(name, "missing parts", s.count(None), "of", len(rows)); continue
    t = [r["total"] / 1e6 for r in s]; o = sorted(t)
    kinds = ["p" if "stage_frame" in r or "painter" in r else "m" if "queue present" in r else "s" for r in s]
    part = lambda k: [x for x, y in zip(t, kinds) if y == k]
    m = lambda x: st.mean(x) if x else 0
    print(f"{name:40} {m(t):8.3f} {st.median(t):7.3f} {o[227]:7.2f} {o[237]:7.2f} {o[-1]:7.2f} {len(part('p')):7} {m(part('p')):7.2f} {len(part('m')):6} {m(part('m')):7.3f} {len(part('s')):5} {m(part('s')):6.3f}")
    print("   ", "".join(kinds))
