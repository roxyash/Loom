#!/bin/bash
# profile.sh MODE [HZ] : perf (CPU clock, no hardware counters in this machine) of one run, callchains from the unwind tables, samples of the measured part only, table by profile.py
m=$1 hz=${2:-1999}; : "${R:=$HOME/r}"; export R; T=$(cd "$(dirname "$0")" && pwd); K=${K:-$HOME/kit/tools}; scene=media-grid-zoom; o=$R/perf/$m; mkdir -p $o $R/tool; rm -f $o/*
P=${PERF:-$(ls /usr/lib/linux-tools-*/perf | head -1)}; Z="LOOM_FLIGHT=5 LOOM_FLIGHT_SPLICE=1 LOOM_FLIGHT_WHEEL=1 LOOM_FLIGHT_ROWS=1"
declare -A set=([off]="" [zoom]="$Z" [both]="$Z LOOM_APART=1 GPUI_RENDERER=cpu")
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
cc -shared -fPIC -O2 -o $R/tool/snap.so $T/snap.c -ldl && cc -O2 -o $R/tool/hold $K/hold.c -lX11 || exit 1
taskset -c 2,3 Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $o/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display)
taskset -c 2,3 $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
(cd $R/pkg/joint && env ${set[$m]} SNAP=$o/snap LD_PRELOAD=$R/tool/snap.so taskset -c 0,1 $P record -q -k CLOCK_MONOTONIC -e cpu-clock -F $hz --call-graph dwarf,${STACK:-16384} -o $o/data ./LoomDesktop --bench $scene --frames 240 --json $o/report.json) > $o/log 2>&1; echo "rc $?"; kill $h $x
$P script -i $o/data --no-inline -F comm,tid,time,ip,sym,dso 2> $o/script.err | gzip > $o/script.gz
python3 -I $T/profile.py $o
