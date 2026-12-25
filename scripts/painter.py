# painter.py SCENE NAME=TAG,... : inclusive cost of the painter (and of stage_frame) per step, mean of the plays; the part that photos from the other thread don't touch
import json, os, statistics as st, sys
s, *a = sys.argv[1:]
for key in ("painter", "stage_frame"):
    base = None
    for x in a:
        n, tags = x.split("="); v = []
        for t in tags.split(","):
            t, _, k = t.partition(":"); r = {q["part"]: q.get(key, 0) / 1e6 for q in json.load(open(os.path.expanduser(f"~/r/cg/{t}-{s}{'-P_' + k if k else ''}/frames.json")))}; v.append(st.mean(r[f + 31] for f in range(240)))
        m = st.mean(v); base = base or m; print(f"| {s} | {key} | {n} | {len(v)} | {m:.4f} | {min(v):.4f} to {max(v):.4f} | {(m / base - 1) * 100:+.2f} % |")
