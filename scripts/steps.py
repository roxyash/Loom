"""steps.py PKG... : change step / the step after, dearest six, mean, p99, max of media-grid-zoom"""
import json,sys
for n in sys.argv[1:]:
    r={x["part"]:x["total"]/1e6 for x in json.load(open(f"/root/r/cg/{n}-media-grid-zoom/frames.json"))}; t=[r[f+31] for f in range(240)]; o=sorted(t)
    print(f"{n:8}"," ".join(f"{s}:{t[s]:.1f}/{t[s+1]:.1f}" for s in (2,26,50,74,98,122,146,170,194,218)), "mean",round(sum(t)/240,2),"p99",round(o[-3],2),"max",round(o[-1],2),"top6",sorted(range(240),key=lambda f:-t[f])[:6])
