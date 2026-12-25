"""callers.py BASE OTHER PATTERN... : who calls the functions that match, difference of calls and cost"""
import sys,os,re,subprocess
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import cg
from collections import Counter
P=[cg.Profile(p) for p in sys.argv[1:3]]
for pat in sys.argv[3:]:
    n=[Counter(),Counter()]; v=[Counter(),Counter()]
    for i,p in enumerate(P):
        for (a,b),c in p.edges.items():
            if re.search(pat,b[0]): v[i][a[0]]+=c; n[i][a[0]]+=p.calls[a,b]
    keys=sorted(set(v[0])|set(v[1])); de=dict(zip(keys,subprocess.run(["swift","demangle","-compact","-simplified"],input="\n".join(keys),capture_output=True,text=True).stdout.split("\n")))
    print("==",pat,sum(n[0].values()),sum(n[1].values()))
    for k in sorted(keys,key=lambda k:-abs(v[1][k]-v[0][k]))[:14]: print(f"{(v[1][k]-v[0][k])/1e6:+6.2f} calls {n[0][k]:6} {n[1][k]:6} {de[k][:130]}")
