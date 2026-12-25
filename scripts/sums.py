"""sums.py A.sums B.sums : steps whose pictures differ, all of them"""
import sys
def L(p): return {int(l.split()[0]):l.split() for l in open(p)}
a,b=L(sys.argv[1]),L(sys.argv[2]); bad=[t for t in range(240) if t not in a or t not in b or a[t][1]!=b[t][1]]
k="".join(b[t][2] if t in b else "?" for t in range(240)); import collections
print("equal",240-len(bad),"others",bad); print(k,dict(collections.Counter(k)))
