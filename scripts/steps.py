# steps.py SCENE A=TAG,... B=TAG,... : per step the median and the minimum over the plays, B against A; then every split of all plays into two halves as the noise
import itertools, json, os, statistics as st, sys
s, a, b = sys.argv[1:]
def load(x):
    out = []
    for t in x.split("=")[1].split(","):
        t, _, k = t.partition(":"); r = {q["part"]: q["total"] / 1e6 for q in json.load(open(os.path.expanduser(f"~/r/cg/{t}-{s}{'-P_' + k if k else ''}/frames.json")))}; out.append([r[f + 31] for f in range(240)])
    return out
A, B = load(a), load(b)
def by(f, X): return [f(p[i] for p in X) for i in range(240)]
for name, f in (("median", st.median), ("minimum", min)):
    x, y = by(f, A), by(f, B); d = [q - p for p, q in zip(x, y)]
    print(f"{name} of the plays per step: {st.mean(x):.4f} to {st.mean(y):.4f}, {100 * (st.mean(y) / st.mean(x) - 1):+.3f} %; difference per step: median {st.median(d):+.5f} M, dearer in {sum(v > 0 for v in d)} of 240, larger than 0.05 M in {sum(abs(v) > .05 for v in d)}")
    P, n, real, seen = A + B, len(A), abs(st.mean(y) - st.mean(x)), []
    for c in itertools.combinations(range(len(P)), n):
        g = [P[i] for i in c]; h = [P[i] for i in range(len(P)) if i not in c]; seen.append(abs(st.mean(by(f, h)) - st.mean(by(f, g))))
    print(f"  a random split into two halves is as far apart or further in {sum(v >= real - 1e-12 for v in seen)} of {len(seen)} splits")
