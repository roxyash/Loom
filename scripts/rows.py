# rows.py SCENE NAME=TAG,TAG... : mean over all 240 steps of each run, their means, median, p95, p99, max; TAG is the folder in ~/r/cg up to -SCENE, a play number goes as TAG:K
import json, os, sys, statistics as st
s, *a = sys.argv[1:]; base = None
print("| side | runs | mean | of the runs | to main | median | p95 | p99 | max |\n|" + "---|" * 9)
for x in a:
    n, tags = x.split("="); v = []
    for t in tags.split(","):
        t, _, k = t.partition(":"); r = {q["part"]: q["total"] / 1e6 for q in json.load(open(os.path.expanduser(f"~/r/cg/{t}-{s}{'-P_' + k if k else ''}/frames.json")))}
        o = sorted(r[f + 31] for f in range(240)); v.append((st.mean(o), st.median(o), o[227], o[237], o[-1]))
    m = [st.mean(q) for q in zip(*v)]; base = base or m[0]; ms = [q[0] for q in v]
    print(f"| {n} | {len(v)} | {m[0]:.3f} | {', '.join(f'{q:.3f}' for q in ms)} | {(m[0] / base - 1) * 100:+.2f} % | {m[1]:.3f} | {m[2]:.2f} | {m[3]:.2f} | {m[4]:.2f} |")
