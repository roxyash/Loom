#!/bin/bash
# after.sh PKG x11|wayland : the painter panics while the wheel turns; what the window shows then, after an uncovering and after a click. Off is the picture to compare with
: "${R:=$HOME/r}"; pkg=$1 sys=$2
one() { tag=$1; shift; o=$R/after/$sys-$tag; rm -rf $o; mkdir -p $o; export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1) LOOM_CRASH=$o/crash
 if [ $sys = x11 ]; then Xvfb -displayfd 3 -screen 0 1000x800x24 3> $o/display > /dev/null 2>&1 & x=$!; for i in $(seq 50); do [ -s $o/display ] && break; sleep .1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display); unset WAYLAND_DISPLAY
 else S=$(mktemp -d /tmp/sw.XXXXXX); bash $HOME/kit/sway.sh $S 1 1000 800 > /dev/null; . $S/env; unset DISPLAY; x=$(cat $S/pid); mkfifo $S/ptr; $R/tool/vptr 1000 800 < $S/ptr & exec 7> $S/ptr; fi
 (cd $R/pkg/$pkg && exec ./LoomDesktop $R/hand/hand.loom --size 700x600 "$@") > $o/log 2>&1 7>&- & p=$!; sleep 3
 if [ $sys = x11 ]; then w=$(xdotool search --onlyvisible --name Hand | head -1); xdotool windowmove $w 20 20; shot() { ffmpeg -v error -f x11grab -draw_mouse 0 -video_size 1000x800 -i $DISPLAY -frames:v 1 -y $o/$1.png; }; at() { xdotool mousemove --window $w $1 $2; }; wheel() { xdotool click 5; }; press() { xdotool click 1; }; cover() { xclock -geometry 300x300+50+50 & c=$!; sleep .7; kill $c; }
 else swaymsg -q '[title="Hand"] move absolute position 20 20'; shot() { grim -l 1 $o/$1.png; }; at() { echo "move $((20+$1)) $((20+$2))" >&7; }; wheel() { echo "wheel 1" >&7; }; press() { echo "click left" >&7; }; cover() { swaymsg -q '[title="Hand"] move scratchpad'; sleep .5; swaymsg -q '[title="Hand"] scratchpad show, move absolute position 20 20'; }; fi
 at 300 400; for i in $(seq 5); do wheel; done; sleep 2.5; shot a-before; touch $LOOM_CRASH; wheel; sleep 2.5; shot b-crashed; cover; sleep 1; shot c-uncovered; at 40 32; press; sleep 1; shot d-clicked; at 300 400; wheel; sleep 2.5; shot e-wheel
 [ $sys = x11 ] && echo "$sys $tag children $(xwininfo -id $w -children | grep -c '^ *0x')"; kill $p; [ $sys = x11 ] || exec 7>&-; sleep .3; kill $x; echo "$sys $tag: $(grep -vc glass $o/log) lines, $(grep -v glass $o/log | head -3 | paste -sd'|' | cut -c1-260)"; }
(one off) & (one on --render-thread) & wait; for f in a-before b-crashed c-uncovered d-clicked e-wheel; do python3 -I - $R/after/$sys-off/$f.png $R/after/$sys-on/$f.png $sys $f <<'P'
import sys, numpy as np
from PIL import Image
a,b=[np.asarray(Image.open(p).convert("RGB")).astype(int) for p in sys.argv[1:3]]; d=abs(a-b).max(2); print(*sys.argv[3:],"different pixels",(d>0).sum(),"largest",d.max())
P
done
