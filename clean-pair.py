"""clean-pair.py FOLDER TICKS REFERENCE RUN... : in how many of 240 steps are the pictures of RUN those of REFERENCE, byte for byte"""
import collections, os, sys
folder, ticks, base, *runs = sys.argv[1:]
def load(run):
    rows = {int(l.split()[0]): l.split() for l in open(f"{folder}/{run}.sums")}
    return [rows.get(t) for t in range(240)], sum(1 for t in rows if t < 0)
one, warm = load(base); print(f"{base}: {sum(r is not None for r in one)} of 240 steps, {warm} before them, {len({r[1] for r in one if r})} different pictures, size {one[0][3:] if one[0] else None}")
print("  kinds", "".join(r[2] if r else "?" for r in one))
for run in runs:
    two, _ = load(run); bad = [t for t in range(240) if not one[t] or not two[t] or one[t][1] != two[t][1] or one[t][1] == "none"]
    kinds = "".join(r[2] if r else "?" for r in two)
    print(f"== {run} against {base}: equal in {240 - len(bad)} of 240, others {bad[:120]}")
    if bad:
        same = {k: (sum(one[t][1] == two[t + k][1] != "none" for t in range(240) if 0 <= t + k < 240 and one[t] and two[t + k]), 240 - abs(k)) for k in (-2, -1, 1, 2)}
        for k, (hits, of) in same.items(): print(f"  shifted by {k:+} steps: equal in {hits} of {of}" + (f", the run is main's run {abs(k)} step(s) {'late' if k > 0 else 'early'}" if hits == of else ""))
    print("  kinds", kinds, dict(collections.Counter(kinds)))
    print("  m moved, a full because asked, c full because the kept scene could not, f full, i idle")
    for t in [] if ticks == "-" else map(int, ticks.split(",")):
        x, y = (f"{folder}/{r}.{t}" for r in (base, run))
        if not os.path.exists(x) or not os.path.exists(y): continue
        x, y = open(x, "rb").read(), open(y, "rb").read(); wide = int(one[t][3])
        off = [i for i in range(0, min(len(x), len(y)), 4) if x[i:i + 4] != y[i:i + 4]] if x != y else []
        most = max((abs(p - q) for i in off for p, q in zip(x[i:i + 4], y[i:i + 4])), default=0)
        area = [min(i // 4 % wide for i in off), min(i // 4 // wide for i in off), max(i // 4 % wide for i in off), max(i // 4 // wide for i in off)] if off else None
        print(f"  step {t} {kinds[t]}: {len(off)} pixels differ, largest channel step {most}, inside {area}")
