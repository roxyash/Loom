"""overlaps.py LOG : pairs of photos where the later covers a part of the earlier: how many a step, how large"""
import sys, collections
frames=[]
for line in open(sys.argv[1]):
    p=line.split()
    if p[0]=="frame": now=[]; frames.append(now)
    elif p[0]=="photo": now.append([round(float(v)) for v in p[1:5]])
frames=frames[-260:]; sizes=[]; perframe=[]
for items in frames:
    n=0
    for i,b in enumerate(items):
        for a in items[:i]:
            w=min(a[2],b[2])-max(a[0],b[0]); h=min(a[3],b[3])-max(a[1],b[1])
            if w>0 and h>0: sizes.append((w,h)); n+=1
    perframe.append(n)
k=len(frames); total=sum(w*h for w,h in sizes)
print(f"pairs a step {len(sizes)/k:.1f}, most in a step {max(perframe)}, steps without any {sum(n==0 for n in perframe)} of {k}, M pixels a step {total/k/1e6:.3f}")
for least in (1,64,128,256,512,1024,2048,4096,8192):
    kept=[w*h for w,h in sizes if w*h>=least and min(w,h)>=4]
    print(f"at least {least:5d} pixels and 4 wide: pairs {len(kept)/k:6.1f}, share of the pixels {sum(kept)/total*100:5.1f} %")
