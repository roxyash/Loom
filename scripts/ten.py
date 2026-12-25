"""ten.py MAIN FRAMES... : mean of 240 steps, the 10 dearest steps of MAIN, the step after each, p99 (third largest), max"""
import json,sys,statistics as st
def load(p):
    rows={r["part"]:r["total"]/1e6 for r in json.load(open(p))}; return [rows[f+31] for f in range(240)]
base=load(sys.argv[1]); ten=sorted(sorted(range(240),key=lambda f:-base[f])[:10]); print("ten dearest of main:",ten)
for p in sys.argv[1:]:
    t=load(p); o=sorted(t); n=[f+1 for f in ten if f<239]
    print(f"{p.split('/')[-2]:34} mean {st.mean(t):7.3f} ten {st.mean(t[f] for f in ten):7.2f} after {st.mean(t[f] for f in n):7.2f} median {st.median(t):7.3f} p99 {o[-3]:6.2f} max {o[-1]:6.2f}  ten: {' '.join(f'{t[f]:.1f}' for f in ten)}")
