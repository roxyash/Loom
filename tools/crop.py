import sys, zlib, struct
from PIL import Image
out, step, box, *dirs = sys.argv[1:]; box=tuple(map(int,box.split(","))); ims=[]
for d in dirs:
    b=open(f"{d}/{step}.z","rb").read(); w,h=struct.unpack("ii",b[:8]); ims.append(Image.frombytes("RGB",(w,h),zlib.decompress(b[8:]),"raw","BGRX").crop(box))
w,h=ims[0].size; s=Image.new("RGB",(w*2,(h*2+6)*len(ims)),"red")
for i,m in enumerate(ims): s.paste(m.resize((w*2,h*2)),(0,i*(h*2+6)))
s.save(out)
