"""holes.py LOG : the background without what photos hide, on cells of 8 to 64 pixels: rectangles a step and pixels left (an outer row of cells may be painted twice)"""
import sys
frames=[]
for line in open(sys.argv[1]):
    p=line.split()
    if p[0]=="frame": now=[]; frames.append(now)
    elif p[0]=="photo" and p[7]=="1": now.append([round(float(v)) for v in p[1:5]])
frames=frames[-260::4]; W,H=1800,1360
def runs(m,n):
    out=[]; x=0
    while x<n:
        if m>>x&1:
            s=x
            while x<n and m>>x&1: x+=1
            out.append((s,x))
        else: x+=1
    return out
for c in (8,16,32,64):
    nx,ny=-(-W//c),-(-H//c); full=(1<<nx)-1; rects=area=0; few=0; most=0
    for items in frames:
        rows=[0]*ny
        for l,t,r,b in items:
            x0,x1=-(-l//c),(r//c if r<W else nx); y0,y1=-(-t//c),(b//c if b<H else ny)
            if x1>x0:
                m=((1<<(x1-x0))-1)<<x0
                for y in range(y0,y1): rows[y]|=m
        open_={}; n=0
        for y in range(ny+1):
            now=runs(~rows[y]&full,nx) if y<ny else []
            nxt={r:open_.get(r,y) for r in now}
            for r,s in open_.items():
                if r not in nxt: n+=1; area+=(min(r[1]*c,W)-r[0]*c)*(min(y*c,H)-s*c)
            open_=nxt
        rects+=n; most=max(most,n)
    k=len(frames); print(f"cells of {c:2d}: rectangles a step {rects/k:6.1f}, most {most}, background left {area/k/W/H:.3f} windows")
