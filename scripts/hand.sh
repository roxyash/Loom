#!/bin/bash
# hand.sh PKG TAG [ARGS or NAME=VALUE...] : the list by hand on X11: scroll, resize during it, click, menu, hide and show, cover and uncover, second window, close. Pictures of the root window in $R/hand/TAG
: "${R:=$HOME/r}"; pkg=$1 tag=$2; shift 2; o=$R/hand/$tag; rm -rf $o; mkdir -p $o; envs=(); args=(); for a in "$@"; do case $a in *=*) envs+=("$a");; *) args+=("$a");; esac; done
Xvfb -displayfd 3 -screen 0 1400x1000x24 3> $o/display > /dev/null 2>&1 & x=$!; for i in $(seq 50); do [ -s $o/display ] && break; sleep 0.1; done
export DISPLAY=:$(tr -d '[:space:]' < $o/display) GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
(cd $R/pkg/$pkg && exec env "${envs[@]}" ./LoomDesktop $R/hand/hand.loom --size 700x600 --verbose "${args[@]}") > $o/log 2>&1 & p=$!
shot() { ffmpeg -v error -f x11grab -draw_mouse 0 -video_size 1400x1000 -i $DISPLAY -frames:v 1 -y $o/$1.png; }
w=; for i in $(seq 60); do w=$(xdotool search --onlyvisible --name Hand 2>/dev/null | head -1); [ -n "$w" ] && break; kill -0 $p || { cat $o/log; kill $x; exit 1; }; sleep .2; done; echo "window $w children: $(xwininfo -id $w -children | grep -c '^ *0x')"; sleep 1.5; xdotool windowfocus $w; sleep .4; shot 01-start
xdotool mousemove --window $w 40 40 click 1; sleep .7; shot 02-click
xdotool mousemove --window $w 300 400; for i in $(seq 10); do xdotool click 5; done; sleep 1.2; shot 03-wheel
(for i in $(seq 40); do xdotool click 5; sleep .02; done) & s=$!; for n in 720x610 800x650 900x700 860x640 760x620; do sleep .12; xdotool windowsize $w ${n%x*} ${n#*x}; done; wait $s; sleep 1.5; shot 04-resized; xwininfo -id $w -tree | grep -E "x[0-9]+\+" > $o/tree
xdotool mousemove --window $w 292 32 click 3; sleep .8; shot 05-menu; xdotool mousemove --window $w 312 72 click 1; sleep .6; shot 06-menu-closed
xdotool windowunmap $w; sleep 1; shot 07-hidden; xdotool windowmap $w; sleep 1.2; shot 08-shown-again
xclock -geometry 400x400+100+100 & c=$!; sleep .8; shot 09-covered; kill $c; sleep .8; shot 10-uncovered
xdotool windowfocus $w; xdotool mousemove --window $w 208 32 click 1; sleep 1.5; shot 11-second; echo "windows: $(xdotool search --onlyvisible --name '.' 2>/dev/null | while read v; do xdotool getwindowname $v; done | paste -sd,)"
xdotool mousemove --window $w 300 400; for i in $(seq 30); do xdotool click 4; done; b=$(date +%s%N); python3 -I - $w <<'P'
import ctypes, sys
x=ctypes.CDLL("libX11.so.6"); x.XOpenDisplay.restype=ctypes.c_void_p; d=ctypes.c_void_p(x.XOpenDisplay(None)); w=int(sys.argv[1])
x.XInternAtom.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_int]; x.XInternAtom.restype=ctypes.c_ulong
class E(ctypes.Structure): _fields_=[("type",ctypes.c_int),("serial",ctypes.c_ulong),("send",ctypes.c_int),("d",ctypes.c_void_p),("window",ctypes.c_ulong),("mt",ctypes.c_ulong),("format",ctypes.c_int),("l",ctypes.c_long*5),("pad",ctypes.c_long*24)]
e=E(33,0,1,d,w,x.XInternAtom(d,b"WM_PROTOCOLS",0),32); e.l[0]=x.XInternAtom(d,b"WM_DELETE_WINDOW",0)
x.XSendEvent.argtypes=[ctypes.c_void_p,ctypes.c_ulong,ctypes.c_int,ctypes.c_long,ctypes.c_void_p]; x.XSendEvent(d,w,0,0,ctypes.byref(e)); x.XFlush(d)
P
for i in $(seq 100); do xwininfo -id $w > /dev/null 2>&1 || break; sleep .05; done; echo "closed after $(( ($(date +%s%N)-b)/1000000 )) ms"; sleep .6; shot 12-first-closed
for v in $(xdotool search --onlyvisible --name '.' 2>/dev/null); do xdotool windowclose $v 2>/dev/null; done; sleep 1; if kill -0 $p 2>/dev/null; then echo "program still runs"; kill $p; else wait $p; echo "program ended rc $?"; fi; kill $x; grep -viE "^$" $o/log | tail -5
