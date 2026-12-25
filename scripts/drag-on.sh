#!/bin/bash
# drag.sh PKG TAG [ARGS] : drags a file view of demo/shelf.loom inside its window on X11, picture while the button is held
: "${R:=$HOME/r}"; pkg=$1 tag=$2; shift 2; o=$R/hand/$tag; mkdir -p $o; rm -f $o/display
Xvfb -displayfd 3 -screen 0 1400x1000x24 3> $o/display > /dev/null 2>&1 & x=$!; for i in $(seq 50); do [ -s $o/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display) GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
(cd $R/pkg/$pkg && exec env LOOM_APART=1 GPUI_RENDERER=cpu ./LoomDesktop $R/hand/shelf.loom --size 700x500 --verbose "$@") > $o/log 2>&1 & p=$!
for i in $(seq 60); do w=$(xdotool search --onlyvisible --name '.' 2>/dev/null | head -1); [ -n "$w" ] && break; sleep .2; done; sleep 1.5; xdotool windowfocus $w
shot() { ffmpeg -v error -f x11grab -draw_mouse 0 -video_size 1400x1000 -i $DISPLAY -frames:v 1 -y $o/$1.png; }
shot a; xdotool mousemove --window $w ${AT:-80 140} mousedown 1; for i in $(seq 25); do xdotool mousemove_relative -- 10 8; sleep .03; done; sleep .5; shot b; xdotool mouseup 1; sleep .5; shot c; kill $p; sleep .3; kill $x; tail -3 $o/log
