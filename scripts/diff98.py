"""diff98.py KEEP_MAIN KEEP_OTHER : functions whose self or inclusive cost differs most between the same step of two packages"""
import sys,re,subprocess,collections; sys.path.insert(0,"/root/kit/tools"); import cg
a,b=(cg.Profile(p) for p in sys.argv[1:3]); print("total",a.total/1e6,b.total/1e6,"difference",round((b.total-a.total)/1e3),"K")
def norm(n): return re.sub(r"::h[0-9a-f]{16}|'\d+$|\{closure[^}]*\}","",n)
def table(p):
    s=collections.Counter(); i=collections.Counter(); c=collections.Counter()
    for (f,o),v in p.self_cost.items(): s[norm(f)]+=v
    for (x,y),v in p.edges.items():
        if norm(x[0])!=norm(y[0]): i[norm(y[0])]+=v
    for (x,y),v in p.calls.items(): c[norm(y[0])]+=v
    return s,i,c
(sa,ia,ca),(sb,ib,cb)=table(a),table(b)
def dem(names):
    r=subprocess.run(["/opt/swift/usr/bin/swift-demangle","--simplified","--compact"],input="\n".join(names),capture_output=True,text=True).stdout.split("\n"); return dict(zip(names,r))
for title,x,y in (("SELF",sa,sb),("INCLUSIVE",ia,ib)):
    d={n:y[n]-x[n] for n in set(x)|set(y)}; top=sorted(d,key=lambda n:-abs(d[n]))[:int(sys.argv[3]) if len(sys.argv)>3 else 32]; D=dem(top); print(title,"K main / other / difference, calls main / other")
    for n in top: print(f"{x[n]/1e3:9.0f} {y[n]/1e3:9.0f} {d[n]/1e3:+8.0f}  {ca[n]:6} {cb[n]:6}  {D[n][:150]}")
