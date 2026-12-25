#!/bin/bash
# perf.sh SCENE ROUNDS SIDE=COMMAND... : perf of the main thread of every side in turns, cpu-clock, kernel symbols. LoomDesktop is unwound from its unwind tables (Rust has no frame pointers), GTK by frame pointers. Result $R/perf/SCENE-SIDE-N.{data,meter}
# Cores 2 and 3 as in rounds.py. The marks of the frame meter are CLOCK_MONOTONIC, perf writes with the same clock, so split.py cuts the 240 steps out
scene=$1; rounds=$2; shift 2; : "${R:=$HOME/r}"; o=$R/perf; mkdir -p $o; meter=$NB/out/meter
perf=${PERF:-$(ls /usr/lib/linux-tools*/perf | head -1)}
export GDK_BACKEND=x11 GTK_A11Y=none VK_INSTANCE_LAYERS=VK_LAYER_LOOM_frame_meter VK_LAYER_PATH=$meter FRAME_METER_FIRST=30 FRAME_METER_COUNT=240 FRAME_METER_EXIT=1; unset WAYLAND_DISPLAY
for n in $(seq $rounds); do for side in "$@"; do
  name=${side%%=*}; call=${side#*=}; f=$o/$scene-$name-$n; rm -f $f.*
  if [[ $name == gtk* ]]; then graph=fp; hz=10000; args=(--scene $scene --data $NB/out/data --frames 240 --settle 620); extra=GSK_RENDERER=vulkan; else graph=dwarf,16384; hz=5000; args=(--bench $scene --frames 240 --json /dev/null); extra=GPUI_RENDERER=wgpu; fi
  (for i in $(seq 100); do w=$(xdotool search --onlyvisible --name $scene 2>/dev/null | tail -n 1); [ -n "$w" ] && { xdotool windowfocus $w 2>/dev/null; break; }; sleep 0.1; done) &
  taskset -c 2,3 $perf record -q -k CLOCK_MONOTONIC -e cpu-clock -F $hz --call-graph $graph -m 32768 -o $f.data -- env $extra FRAME_METER_OUT=$f.meter LD_PRELOAD=$meter/libframe_meter.so $call "${args[@]}" > $f.log 2>&1
  wait; [ -s $f.meter ] && echo "$scene $name $n ok $(stat -c %s $f.data)" || { echo "$scene $name $n FAILED"; tail -n 4 $f.log; }
done; done
