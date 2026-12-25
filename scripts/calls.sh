#!/bin/bash
# calls.sh SCENE SIDE=COMMAND... : system calls of the main thread inside the 240 steps, by name, from strace -tt of that one thread; a run of its own, never beside a clock
scene=$1; shift; : "${R:=$HOME/r}"; o=$R/calls; mkdir -p $o; meter=$NB/out/meter
export GDK_BACKEND=x11 GTK_A11Y=none VK_INSTANCE_LAYERS=VK_LAYER_LOOM_frame_meter VK_LAYER_PATH=$meter FRAME_METER_FIRST=30 FRAME_METER_COUNT=240 FRAME_METER_EXIT=1; unset WAYLAND_DISPLAY
for side in "$@"; do name=${side%%=*}; call=${side#*=}; f=$o/$scene-$name; rm -f $f.*
  if [[ $name == gtk* ]]; then args=(--scene $scene --data $NB/out/data --frames 240 --settle 620); extra=GSK_RENDERER=vulkan; else args=(--bench $scene --frames 240 --json /dev/null); extra=GPUI_RENDERER=wgpu; fi
  (for i in $(seq 200); do w=$(xdotool search --onlyvisible --name $scene 2>/dev/null | tail -n 1); [ -n "$w" ] && { xdotool windowfocus $w 2>/dev/null; break; }; sleep 0.1; done) &
  env $extra FRAME_METER_OUT=$f.meter LD_PRELOAD=$meter/libframe_meter.so taskset -c 2,3 $call "${args[@]}" > $f.log 2>&1 & p=$!
  for i in $(seq 100); do pid=$(pgrep -n -f -- "$scene" 2>/dev/null); [ -n "$pid" ] && grep -q frame_meter /proc/$pid/maps 2>/dev/null && break; sleep 0.02; done
  strace -q -T -ttt -k -p $pid -o $f.strace 2>/dev/null & t=$!
  wait $p; wait $t; echo "$scene $name $(wc -l < $f.strace) lines, meter $(stat -c %s $f.meter 2>/dev/null)"
done; wait
