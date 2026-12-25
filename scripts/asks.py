"""asks.py LOG_A LOG_B : photos asked for (step, bitmap size, picture), compared as sets; ids are matched through the bitmap"""
import sys,collections
def L(p):
    ask={};came={}
    for l in open(p,errors="replace"):
        w=l.split()
        if l.startswith("ASK "): ask[w[2]]=int(w[1])
        elif l.startswith("CAME ") and w[2] in ask: came[w[2]]=(w[3],w[4],int(w[1]))
    return collections.Counter((ask[i],came[i][0],came[i][1]) for i in came), len(ask)
(a,na),(b,nb)=L(sys.argv[1]),L(sys.argv[2]); print("asked",na,nb,"same step, size and picture",sum((a&b).values()))
key=lambda c:collections.defaultdict(list,{}) 
da,db=a-b,b-a; pb=collections.defaultdict(list)
for (s,w,h),n in db.items(): pb[(w,h)]+= [s]*n
moved=[];only=[]
for (s,w,h),n in sorted(da.items()):
    for _ in range(n):
        if pb[(w,h)]: moved.append((s,pb[(w,h)].pop(0),w))
        else: only.append((s,w))
print("same photo and size at another step (A step, B step, size):",collections.Counter(moved)); print("only A (step,size):",collections.Counter(only)); print("only B:",collections.Counter((s,w) for (w,h),l in pb.items() for s in l))
