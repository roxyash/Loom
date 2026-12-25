import json,statistics as st,math,os
root=os.path.expanduser("~/r/cg/")
for s in ("media-grid-fling","media-grid-zoom"):
    o={}
    for k in ("base","send"):
        o[k]=[];p99=[];mid=[]
        for i in ("","-AGAIN_1","-AGAIN_2","-AGAIN_3","-AGAIN_4","-AGAIN_5"):
            f=f"{root}{k}-{s}{i}/frames.json"
            if not os.path.exists(f): continue
            r={x["part"]:x["total"]/1e6 for x in json.load(open(f))}; v=[r[j+31] for j in range(240)]
            o[k].append(v); p99.append(sorted(v)[237]); mid.append(st.median(v))
        m=[st.mean(v) for v in o[k]]
        print(s,k,len(m),"runs means",[round(x,3) for x in m],"mean %.4f sd %.4f"%(st.mean(m),st.stdev(m)),"median %.4f"%st.mean(mid),"p99 %.2f [%.2f to %.2f]"%(st.mean(p99),min(p99),max(p99)))
    a,b=[[st.median(v[j] for v in o[k]) for j in range(240)] for k in ("base","send")]
    d=[y-x for x,y in zip(a,b)]
    ma,mb=[[st.mean(v) for v in o[k]] for k in("base","send")]
    print("   send-base of means %.4f standard error %.4f"%(st.mean(mb)-st.mean(ma),math.sqrt(st.variance(ma)/len(ma)+st.variance(mb)/len(mb))),"; per step medians over runs: mean diff %.4f median diff %.4f"%(st.mean(d),st.median(d)))
    lo=[[min(v[j] for v in o[k]) for j in range(240)] for k in ("base","send")]
    print("   cheapest run per step: base %.4f send %.4f"%tuple(map(st.mean,lo)))
    calm=[j for j in range(240) if max(v[j] for v in o["base"])-min(v[j] for v in o["base"])<.1]
    if calm: print("   calm steps",len(calm),"diff of mean %.4f"%(st.mean(st.mean(v[j] for v in o["send"])-st.mean(v[j] for v in o["base"]) for j in calm)))
