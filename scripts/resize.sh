#!/bin/bash
# resize.sh PKG TAG [ARGS] : films the X server at 60 fps while the window gets 24 new sizes, counts black pixels inside the window per film frame (the root is black, the document has no black area)
: "${R:=$HOME/r}"; pkg=$1 tag=$2; shift 2; o=$R/resize/$tag; rm -rf $o; mkdir -p $o
Xvfb -displayfd 3 -screen 0 1000x800x24 3> $o/display > /dev/null 2>&1 & x=$!; for i in $(seq 50); do [ -s $o/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display) GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
(cd $R/pkg/$pkg && exec ./LoomDesktop $R/hand/hand.loom --size 400x400 "$@") > $o/log 2>&1 & p=$!
for i in $(seq 60); do w=$(xdotool search --onlyvisible --name Hand 2>/dev/null | head -1); [ -n "$w" ] && break; sleep .2; done; sleep 1; xdotool windowmove $w 0 0; sleep .5
ffmpeg -v error -f x11grab -framerate 60 -draw_mouse 0 -video_size 1000x800 -i $DISPLAY -t 4 -c:v rawvideo -pix_fmt gray -f rawvideo -y $o/film.raw & f=$!; sleep .6
for i in $(seq 24); do xdotool windowsize $w $((400+i*20)) $((400+i*14)); sleep .1; done; wait $f; kill $p; sleep .2; kill $x
python3 -I - $o/film.raw $tag <<'P'
import sys, numpy as np
a=np.memmap(sys.argv[1],np.uint8).reshape(-1,800,1000); r=[]
for f in a:
    corner=f[:, :]; lit=f>24; cols=np.where(lit[2])[0]; rows=np.where(lit[:,2])[0]
    w=cols.max()+1 if len(cols) else 0; h=rows.max()+1 if len(rows) else 0
    r.append((w,h,int((f[:h,:w]<8).mean()*1000) if w and h else -1))
sizes=[(400+i*20,400+i*14) for i in range(25)]; seen=[(w,h) for w,h,_ in r]
print(sys.argv[2],"film frames",len(r),"no window",sum(b<0 for *_,b in r),"black share per mille max",max(b for *_,b in r),"sizes seen",len(set(seen)),"frames at a size that was never asked",sum(s not in sizes for s in seen), sorted({s for s in seen if s not in sizes})[:6])
P
rm $o/film.raw
