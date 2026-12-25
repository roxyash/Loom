import json,statistics as st,sys
def load(p):
    r={x["part"]:x for x in json.load(open(f"frames/{p}.json"))}; return [r[f+31] for f in range(240)]
ch=list(range(2,240,24)); T={}; rows=[]
for k,p in (("main bed25979","main-media-grid-zoom-AGAIN_8"),("main, run before","main-media-grid-zoom-AGAIN_7"),("check-wheel-25","twentyfive-media-grid-zoom"),("check-wheel-28","twentyeight-media-grid-zoom")):
    r=load(p); t=[x["total"]/1e6 for x in r]; T[k]=t; o=sorted(t); pa=[f for f,x in enumerate(r) if "stage_frame" in x or "painter" in x]; mv=238-len(pa) if "wheel" in k else 0
    rows.append(f"| {k} | {st.mean(t):.2f} | {st.mean(t[f] for f in ch):.2f} | {st.mean(t[f+1] for f in ch):.2f} | {o[-3]:.2f} | {o[-1]:.2f} | {mv} |")
m,w=T["main bed25979"],T["check-wheel-28"]
print("\n".join(rows)); print("painted",pa); print("change",", ".join(f"{f}: {m[f]:.1f} / {w[f]:.1f}" for f in ch))
print("dearer",[(f,round(m[f],1),round(w[f],1)) for f in range(240) if w[f]>m[f]*1.01])
for n,x,y in (("mean",st.mean(m),st.mean(w)),("change",st.mean(m[f] for f in ch),st.mean(w[f] for f in ch)),("p99",sorted(m)[-3],sorted(w)[-3]),("max",max(m),max(w))): print(n,round(x,2),round(y,2),f"{100*(y/x-1):+.1f} %")
