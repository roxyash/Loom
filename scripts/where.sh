# where.sh A.png B.png : pixels that differ, largest step, rectangle
s=$(ffprobe -v error -show_entries stream=width,height -of csv=p=0 $1); for f in $1 $2; do ffmpeg -loglevel error -y -i $f -f rawvideo -pix_fmt rgba $f.raw; done
python3 -I - $1.raw $2.raw $s <<'P'
import sys
a,b=(open(p,"rb").read() for p in sys.argv[1:3]); w,h=map(int,sys.argv[3].split(","))
off=[i//4 for i in range(0,len(a),4) if a[i:i+4]!=b[i:i+4]]
print(f"{len(off)} of {w*h} pixels, step {max(abs(a[4*i+c]-b[4*i+c]) for i in off for c in range(4))}, x {min(i%w for i in off)}-{max(i%w for i in off)}, y {min(i//w for i in off)}-{max(i//w for i in off)}, picture {w}x{h}")
i=off[len(off)//2]; print("example", i%w, i//w, "moved", tuple(a[4*i:4*i+4]), "painted", tuple(b[4*i:4*i+4]))
P
