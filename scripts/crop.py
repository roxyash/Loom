"""crop.py A.z B.z X Y W H OUT.png : two pictures side by side, 4 times larger"""
import sys,zlib,struct,subprocess
a,b,x,y,w,h=sys.argv[1],sys.argv[2],*map(int,sys.argv[3:7])
def part(p):
    d=open(p,"rb").read();W,H=struct.unpack("ii",d[:8]);r=zlib.decompress(d[8:]);return b"".join(r[((y+j)*W+x)*4:((y+j)*W+x+w)*4] for j in range(h))
subprocess.run(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","bgr0","-s",f"{w}x{h*2}","-i","-","-frames:v","1","-vf","scale=iw*4:ih*4:flags=neighbor",sys.argv[7]],input=part(a)+part(b))
