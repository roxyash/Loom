"""split.py A B PART... : self cost by function, B minus A, main thread, kept steps (step + 31)"""
import sys; sys.path.insert(0,"/root/kit/tools"); import cg
from collections import Counter
x,y,*parts=sys.argv[1:]
for part in parts:
    a,b=[cg.Profile(f"/root/r/cg/{t}/keep-{part}") for t in (x,y)]
    print("part",part,a.total,b.total,b.total-a.total)
    A,B=Counter(),Counter()
    for P,Q in((a,A),(b,B)):
        for f,c in P.self_cost.items(): Q[f[0] if not f[0].startswith("0x") else "0x"]+=c
    for x1,k in sorted(((B[k]-A[k],k) for k in set(A)|set(B)),key=lambda v:-abs(v[0]))[:14]: print("  ",x1,A[k],k[:150])
