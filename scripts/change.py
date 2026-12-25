"""change.py [RUN...] : media-grid-zoom, the ten changes of the column count (2, 26, ... 218), each package, each run"""
import json, os, sys
R = os.path.expanduser("~/r/cg/"); C = range(2, 240, 24); base = None
for p in ["main", "one", "two", "three", "last", "cheap1", "cheap2a", "cheap2", "box", "direct"]:
    for run in sys.argv[1:]:
        if not os.path.exists(f"{R}{p}-media-grid-zoom{run}/frames.json"): continue
        t = {r["part"] - 31: r for r in json.load(open(f"{R}{p}-media-grid-zoom{run}/frames.json"))}
        s = [t[f]["total"] / 1e6 for f in range(240)]; o = sorted(s); tick = sum(t[f].get("tick", 0) for f in range(240)) / 240e6
        c = sum(s[f] for f in C) / 10; 
        sf = sum(t[f].get("stage_frame", 0) for f in range(240)) / 240e6
        print(f"| {p}{run} | {sum(s)/240:.3f} | {c:.3f} | {o[237]:.3f} | {o[-1]:.3f} | {tick:.3f} | {sf:.3f} |")
