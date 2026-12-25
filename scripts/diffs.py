"""diffs.py FOLDER A B [WIDTH HEIGHT] : raw pictures of all 240 steps, pixels that differ, how much, and in which rows of the picture"""
import sys,os,numpy as np
from concurrent.futures import ProcessPoolExecutor
f,a,b=sys.argv[1:4]; w,h=(int(x) for x in sys.argv[4:6]) if len(sys.argv)>4 else (1800,1360)
def one(t):
    try: x,y=(np.fromfile(f"{f}/{r}.{t}",np.uint8).reshape(h,w,4).astype(np.int16) for r in (a,b))
    except FileNotFoundError: return t,None
    d=np.abs(x-y).max(2); ys,xs=np.nonzero(d)
    if not len(ys): return t,()
    return t,(len(ys),int((d>8).sum()),int((d>40).sum()),int(d.max()),(int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max())))
if __name__=="__main__":
    kinds={int(l.split()[0]):l.split()[2] for l in open(f"{f}/{b}.sums")}
    with ProcessPoolExecutor(3) as p: r=list(p.map(one,range(240)))
    print("equal",sum(v==() for _,v in r),"missing",sum(v is None for _,v in r))
    for t,v in r:
        if v: print(t,kinds.get(t),"differ",v[0],">8",v[1],">40",v[2],"max",v[3],"area",*v[4])
