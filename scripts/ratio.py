"""ratio.py FILE BASE SIDE... : each side against BASE in the same round: median of the ratios, quartiles, and in how many rounds it is cheaper"""
import json,sys,statistics as st
rows=[json.loads(l) for l in open(sys.argv[1])]; base=sys.argv[2]
for key,name in (("process","all threads, mean"),("process99","all threads, p99"),("driver","threads of the driver"),("own","all but the driver's"),("main","main thread, mean")):
    for side in sys.argv[3:]:
        r=sorted(x[side][key]/x[base][key] for x in rows); q=st.quantiles(r,n=4)
        print(f"{name:24s} {side:14s} {st.median(x[side][key] for x in rows):7.2f} ms against {st.median(x[base][key] for x in rows):7.2f}  ratio {st.median(r):.3f} (quarters {q[0]:.3f} to {q[2]:.3f}), cheaper in {sum(v<1 for v in r)} of {len(r)}")
