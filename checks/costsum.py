import glob,os,statistics as st,collections
S=os.path.dirname(os.path.abspath(__file__))+"/cost/"
d=collections.defaultdict(dict)
for f in glob.glob(S+"*.txt"):
    sc,r,side=os.path.basename(f)[:-4].rsplit('.',2); a,b=open(f).read().split('\n')[:2]
    d[sc,side][r]=[int(x) for x in b.split()]
for sc in sorted({k[0] for k in d}):
    m={}
    for side in ('base','head'):
        runs=d[sc,side]; av=[sum(v)/len(v) for _,v in sorted(runs.items()) if v]
        med=[st.median(v) for _,v in sorted(runs.items()) if v]
        m[side]=(st.median(av),st.median(med)) if av else None
        print(sc,side,'frames',[len(v) for _,v in sorted(runs.items())],'mean',[round(x/1e6,4) for x in av],'median frame',[round(x/1e6,4) for x in med])
    if all(m.values()): print('  mean %+.2f%%, median frame %+.2f%%'%tuple((m['head'][i]/m['base'][i]-1)*100 for i in (0,1)))
