import sys
from PIL import Image
a,b,out=sys.argv[1:4]; import os
names=sorted(n for n in os.listdir(a) if n.endswith(".png")); W=350
rows=[]
for n in names:
    ims=[Image.open(os.path.join(d,n)).convert("RGB") if os.path.exists(os.path.join(d,n)) else Image.new("RGB",(1800,1500)) for d in (a,b)]
    d=sum(1 for p,q in zip(ims[0].getdata(),ims[1].getdata()) if p!=q); print(n,"different pixels",d); rows.append(ims)
s=Image.new("RGB",(4*W*2//2*1+4*W, (len(rows)+3)//4*250+0),"white")
for i,(x,y) in enumerate(rows):
    c=i%4; r=i//4
    s.paste(x.resize((W//1,250)).crop((0,0,W,250)).resize((W,250)),(c*W*1,r*250)) if False else None
s=Image.new("RGB",(8*300,((len(rows)+3)//4)*215),"white")
for i,(x,y) in enumerate(rows):
    c,r=i%4,i//4; s.paste(x.resize((298,213)),(c*600,r*215)); s.paste(y.resize((298,213)),(c*600+300,r*215))
s.save(out)
