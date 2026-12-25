import json,statistics as st,os,sys
sys.path.insert(0,os.path.expanduser("~/kit/tools")); import cg,collections
root=os.path.expanduser("~/r/cg/"); s=sys.argv[1]
def runs(k): return [f"{root}{k}-{s}{i}" for i in ("","-AGAIN_1","-AGAIN_2","-AGAIN_3","-AGAIN_4","-AGAIN_5") if os.path.exists(f"{root}{k}-{s}{i}/frames.json")]
R={k:[{x["part"]:x for x in json.load(open(d+"/frames.json"))} for d in runs(k)] for k in("base","send")}
b,c=[[[r[j+31]["total"]/1e6 for r in R[k]] for j in range(240)] for k in("base","send")]
calm=[j for j in range(240) if max(b[j])-min(b[j])<.1]
d=sorted(((st.mean(c[j])-st.mean(b[j]),j,[round(x,3) for x in b[j]],[round(x,3) for x in c[j]]) for j in calm),key=lambda x:-abs(x[0]))
for x in d[:8]: print("%.3f step %d base %s send %s"%x)
print("calm median diff %.4f, without the 5 largest mean %.4f"%(st.median(x[0] for x in d),st.mean(x[0] for x in d[5:])))
for m in ("painter","Window::draw","Scene::paint","WgpuRenderer::draw","layout","settle"):
    f=lambda k:st.mean(st.mean(r[j+31].get(m,0) for r in R[k])/1e6 for j in calm); print(m,"%.4f %.4f"%(f("base"),f("send")))
for step in map(int,sys.argv[2:]):
    P={k:[cg.Profile(f"{x}/keep-{step+31}") for x in runs(k)] for k in("base","send")}
    print("step",step,{k:[round(p.total/1e6,3) for p in v] for k,v in P.items()})
    t={k:collections.Counter() for k in P}
    for k,v in P.items():
        for p in v:
            for (n,_),x in p.self_cost.items(): t[k][n]+=x/len(v)
    for n in sorted(set(t["base"])|set(t["send"]),key=lambda n:-abs(t["send"][n]-t["base"][n]))[:14]: print("  %9.0f %9.0f %+8.0f %s"%(t["base"][n],t["send"][n],t["send"][n]-t["base"][n],n[:130]))
