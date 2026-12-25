"""tl.py LOG [N]: the N-th play with the carry, one line per frame"""
import sys,re
t=open(sys.argv[1],errors='replace').read().split("T case ")[1:]
for c in t[:int(sys.argv[2]) if len(sys.argv)>2 else 9]:
    print("## case",c.split("\n")[0]); last=None;n=0
    for l in c.split("\n")[1:]:
        if not l.startswith("T "): continue
        l=re.sub(r"at (\d\.\d+)",lambda m:"at %.1f"%(float(m[1])*120),l)
        if "redraw true" in l and "asked" in l: l=re.sub(r"asked .*? at","asked redraw at",l)
        k=re.sub(r"[\d.]+$","",l)
        if k==last: n+=1; end=l; continue
        if n: print("   ... x",n,"until",end)
        print("  ",l[:230]); last=k;n=0
    if n: print("   ... x",n,"until",end)
