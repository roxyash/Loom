# table.py ROW... : markdown rows from frames.json; ROW = TAG[=TITLE]; --all sums every thread
import json, os, sys, statistics as st
a = sys.argv[1:]; key = "all" if "--all" in a else "total"; base = None
for x in a:
    if x.startswith("--"): continue
    if x == "-": base = None; continue
    tag, _, title = x.partition("="); rows = {r["part"]: r for r in json.load(open(os.path.expanduser(f"~/r/cg/{tag}/frames.json")))}
    t = [rows[f + 31][key] / 1e6 for f in range(240)]; o = sorted(t); m = st.mean(t); base = base or m
    print(f"| {title or tag} | {m:.3f} | {(m / base - 1) * 100:+.2f} % | {st.median(t):.3f} | {o[227]:.2f} | {o[237]:.2f} | {o[-1]:.2f} |")
