import sys, os
from PIL import Image, ImageChops
import numpy as np
a,b=sys.argv[1:3]; 
for i in range(240):
    x,y=[os.path.join(d,f"{i}.png") for d in (a,b)]
    if open(x,"rb").read()==open(y,"rb").read(): continue
    p,q=[np.asarray(Image.open(f).convert("RGB")).astype(int) for f in (x,y)]; d=abs(p-q).max(2); r,c=np.where(d>0)
    print(f"{i}:{(d>0).sum()}/{(d>1).sum()}/{d.max()}[{c.min()},{r.min()}-{c.max()},{r.max()}]",end=" ")
print()
