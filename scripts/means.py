# means.py SCENE NAME=TAG,TAG... : mean, p99 and max over several runs, with the spread of the means
import json, os, sys, statistics as st
s, *a = sys.argv[1:]; base = None
for x in a:
    n, tags = x.split("="); v = []
    for t in tags.split(","):
        r = {q["part"]: q["total"] / 1e6 for q in json.load(open(os.path.expanduser(f"~/r/cg/{t}-{s}/frames.json")))}; o = sorted(r[f + 31] for f in range(240)); v.append((st.mean(o), o[237], o[-1]))
    m, p, w = [st.mean(q) for q in zip(*v)]; base = base or m; ms = [q[0] for q in v]
    print(f"| {n} | {len(v)} | {m:.3f} | {min(ms):.3f} to {max(ms):.3f} | {(m / base - 1) * 100:+.2f} % | {p:.2f} | {w:.2f} |")
