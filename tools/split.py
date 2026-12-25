"""split.py BASE_KEEP OTHER_KEEP : functions whose inclusive and self cost differ most, M instructions"""
import sys,os,re,subprocess
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import cg
from collections import Counter
P=[cg.Profile(p) for p in sys.argv[1:3]]
def inc(p):
    c=Counter()
    for (a,b),v in p.edges.items():
        if a!=b: c[b[0]]+=v
    return c
def short(n): return re.sub(r"\s+"," ",n)[:150]
print("total",[round(p.total/1e6,2) for p in P])
for name in ("self","inclusive"):
    if name=="self":
        A,B=[Counter() for _ in P]
        for c,p in zip((A,B),P):
            for k,v in p.self_cost.items(): c[k[0]]+=v
    else: A,B=inc(P[0]),inc(P[1])
    names=subprocess.run(["swift","demangle","-compact"],input="\n".join(sorted(set(A)|set(B))),capture_output=True,text=True).stdout.split("\n")
    de=dict(zip(sorted(set(A)|set(B)),names)); d=sorted(((B[k]-A[k],k) for k in set(A)|set(B)),reverse=True)
    print("==",name)
    for v,k in d[:22]+([(0,"")]+d[-12:]): print(f"{v/1e6:+7.2f} {A[k]/1e6:7.2f} {B[k]/1e6:7.2f} {short(de.get(k,k))}")
