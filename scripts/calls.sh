#!/bin/bash
# calls.sh SCENE SIDE=COMMAND... : system calls of the main thread inside the 240 steps, by name, count and time per step. strace without -f follows the main thread only. A run of its own, never beside a clock; strace itself makes every call dearer, so the times are for comparison only
scene=$1; shift; : "${R:=$HOME/r}"; o=$R/calls; mkdir -p $o; meter=$NB/out/meter
export GDK_BACKEND=x11 GTK_A11Y=none VK_INSTANCE_LAYERS=VK_LAYER_LOOM_frame_meter VK_LAYER_PATH=$meter FRAME_METER_FIRST=30 FRAME_METER_COUNT=240 FRAME_METER_EXIT=1; unset WAYLAND_DISPLAY
for side in "$@"; do name=${side%%=*}; call=${side#*=}; f=$o/$scene-$name; rm -f $f.*
  if [[ $name == gtk* ]]; then args=(--scene $scene --data $NB/out/data --frames 240 --settle 620); extra=GSK_RENDERER=vulkan; else args=(--bench $scene --frames 240 --json /dev/null); extra=GPUI_RENDERER=wgpu; fi
  python3 -c 'import time; print(time.clock_gettime_ns(time.CLOCK_REALTIME) - time.clock_gettime_ns(time.CLOCK_MONOTONIC))' > $f.offset
  strace -q -T -ttt -o $f.strace env $extra FRAME_METER_OUT=$f.meter LD_PRELOAD=$meter/libframe_meter.so $call "${args[@]}" > $f.log 2>&1
  python3 - $f $scene $name <<'P'
import sys, re, json, bisect, collections
f, scene, name = sys.argv[1:]; off = int(open(f + ".offset").read()); marks = [m[0] + off for m in json.load(open(f + ".meter"))["marks"]]; n = len(marks) - 1
count, spent = collections.Counter(), collections.Counter()
for line in open(f + ".strace", errors="replace"):
    m = re.match(r"(\d+)\.(\d+) (\w+)\(.*<([\d.]+)>$", line)
    if m and marks[0] <= int(m[1]) * 10**9 + int(m[2].ljust(9, "0")) < marks[-1]: count[m[3]] += 1; spent[m[3]] += float(m[4]) * 1000
print(f"| {scene} | {name} | {sum(count.values()) / n:.1f} | " + ", ".join(f"{k} {v / n:.2f} ({spent[k] / n:.3f} ms)" for k, v in count.most_common(12)) + " |")
P
done
