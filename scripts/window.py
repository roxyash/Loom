import json,os,statistics as st
root=os.path.expanduser("~/r/cg/"); s="media-grid-fling"
V={}
for k in("base","send"):
    for i in ("","-AGAIN_1","-AGAIN_2","-AGAIN_3","-AGAIN_4","-AGAIN_5"):
        f=f"{root}{k}-{s}{i}/frames.json"
        if os.path.exists(f): V[k+i]=[{x["part"]:x["total"]/1e6 for x in json.load(open(f))}[j+31] for j in range(240)]
low=[min(v[j] for v in V.values()) for j in range(240)]
# a step costs either its cheapest cost or a repaint more: count the repaints, and the rest without them
for n,v in V.items():
    more=[j for j in range(240) if v[j]-low[j]>1]
    print(f"{n:16} mean {st.mean(v):.3f} steps more than 1 M over the cheapest run {len(more):3} their extra sum {sum(v[j]-low[j] for j in more):7.2f}  others mean extra {st.mean(v[j]-low[j] for j in range(240) if j not in more):.4f}  steps 60-75 sum {sum(v[60:76]):.2f}  before the bench steps -",)
common=[j for j in range(240) if all(v[j]-low[j]<1 for v in V.values())]
m={n:st.mean(v[j] for j in common) for n,v in V.items()}
print("steps without a repaint in any run",len(common),{n:round(x,4) for n,x in m.items()})
print("base %.4f send %.4f"%tuple(st.mean(x for n,x in m.items() if n.startswith(k)) for k in("base","send")))
