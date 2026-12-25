#!/bin/bash
# ON='NAME=VALUE ...' in place of GPUI_RENDERER=wgpu, valgrind does not follow a leading env
# cache.sh SCENE FIRST COUNT SIDE=COMMAND... : callgrind with a simulated cache (I1 32 KB, D1 48 KB, last level = the 2 MB L2 of one core) over COUNT steps from step FIRST on, main thread alone. The driver draws its pixels, so its threads use the same simulated cache
scene=$1; first=$2; count=$3; shift 3; : "${R:=$HOME/r}"; o=$R/cache; mkdir -p $o; meter=$NB/out/meter
export GDK_BACKEND=x11 GTK_A11Y=none VK_INSTANCE_LAYERS=VK_LAYER_LOOM_frame_meter VK_LAYER_PATH=$meter FRAME_METER_FIRST=$((first + 30)) FRAME_METER_COUNT=$count FRAME_METER_EXIT=1 FRAME_METER_CALLGRIND=1; unset WAYLAND_DISPLAY
for side in "$@"; do name=${side%%=*}; call=${side#*=}; f=$o/$scene-$first-$name; rm -f $f.*
  if [[ $name == gtk* ]]; then args=(--scene $scene --data $NB/out/data --frames 240 --settle 620); set -- GSK_RENDERER=vulkan; else args=(--bench $scene --frames 240 --json /dev/null); set -- ${ON:-GPUI_RENDERER=wgpu} SWIFT_DETERMINISTIC_HASHING=1; fi
  env "$@" FRAME_METER_OUT=$f.meter LD_PRELOAD=$meter/libframe_meter.so valgrind --tool=callgrind --instr-atstart=no --cache-sim=yes --I1=32768,8,64 --D1=49152,12,64 --LL=2097152,16,64 --separate-threads=yes --fair-sched=yes --dump-line=no --callgrind-out-file=$f.cg $call "${args[@]}" > $f.log 2>&1
  echo "$scene $first $name rc $? $(ls $f.cg* | wc -l) files"; tail -n 1 $f.log
done
