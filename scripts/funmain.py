"""fun.py A B : callgrind files of two runs, self instructions by function over all threads but main, largest differences"""
import sys,glob,re,collections
def read(d):
    c=collections.Counter()
    for f in glob.glob(d+"/cg-*"):
        if not f.endswith("-01"): continue
        names={}; fn=None; skip=False
        for line in open(f,errors="replace"):
            if line.startswith("fn="):
                m=re.match(r"fn=\((\d+)\)(?: (.*))?",line)
                if m.group(2): names[m.group(1)]=m.group(2).strip()
                fn=names.get(m.group(1),"?"); 
            elif line.startswith(("cfn=","cfi=","cob=")):
                if line.startswith("cfn="):
                    m=re.match(r"cfn=\((\d+)\)(?: (.*))?",line)
                    if m.group(2): names[m.group(1)]=m.group(2).strip()
            elif line.startswith("calls="): skip=True
            elif line[:1] in "0123456789+-*":
                if skip: skip=False; continue
                p=line.split()
                if len(p)>=2 and fn: c[re.sub(r"0x[0-9a-f]+","0x",fn)[:90]]+=int(p[-1])
    return c
a,b=read(sys.argv[1]),read(sys.argv[2]); n=int(sys.argv[3]) if len(sys.argv)>3 else 22
print(f"all {sum(a.values())/1e6:.0f} {sum(b.values())/1e6:.0f}")
for k in sorted(set(a)|set(b),key=lambda k:-abs(a[k]-b[k]))[:n]: print(f"{a[k]/1e6:9.0f} {b[k]/1e6:9.0f} {(b[k]-a[k])/1e6:+9.0f}  {k}")
