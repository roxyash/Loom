import sys,collections
c=collections.Counter(l.split('/')[0].strip() for l in open(sys.argv[1]) if '/' in l and ' ' not in l.strip())
n=int(sys.argv[2]); b=[[0,[]] for _ in range(n)]
for k,v in c.most_common():
    m=min(b,key=lambda x:x[0]); m[0]+=v; m[1].append(k)
for i,(v,l) in enumerate(b): open(f"{sys.argv[3]}.{i}",'w').write(','.join(l)); print(i,v)
