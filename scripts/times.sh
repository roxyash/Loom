#!/bin/bash
# times.sh NAME ROUNDS : media-grid-zoom in turns off, zoom, both, off again. The program is pinned to CORES (default 0,1), X server and hold to XCORES (default 2,3). Nothing else may run beside it.
# LP_NO_RAST=1 in the environment: the software driver draws nothing. Results in $R/times/NAME/MODE/ROUND.{json,log,snap}, table by times.py
name=$1 rounds=$2; : "${R:=$HOME/r}"; export R; T=$(cd "$(dirname "$0")" && pwd); K=${K:-$HOME/kit/tools}; scene=media-grid-zoom; out=$R/times/$name; mkdir -p $out $R/tool
Z="LOOM_FLIGHT=5 LOOM_FLIGHT_SPLICE=1 LOOM_FLIGHT_WHEEL=1 LOOM_FLIGHT_ROWS=1"
declare -A set=([off]="" [zoom]="$Z" [both]="$Z LOOM_APART=1 GPUI_RENDERER=cpu" [off2]="")
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 LOOM_APART_TIMES=${SHOWN:-} VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY; [ -n "${SHOWN:-}" ] || unset LOOM_APART_TIMES
cc -shared -fPIC -O2 -o $R/tool/snap.so $T/snap.c -ldl && cc -O2 -o $R/tool/hold $K/hold.c -lX11 || exit 1
taskset -c ${XCORES:-2,3} Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $out/display)
taskset -c ${XCORES:-2,3} $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
for r in $(seq $rounds); do for m in ${MODES:-off zoom both off2}; do
  o=$out/$m; mkdir -p $o; rm -f $o/$r.*; b=$(date +%s.%N)
  (cd $R/pkg/joint && exec env ${set[$m]} ${ENV:-} SNAP=$o/$r.snap LD_PRELOAD=$R/tool/snap.so${EXTRA:+:$EXTRA} taskset -c ${CORES:-0,1} ./LoomDesktop --bench $scene --frames 240 --json $o/$r.json) > $o/$r.log 2>&1 || echo "$m round $r failed: $(tail -2 $o/$r.log)"
  echo "$m $r $(echo "$(date +%s.%N) - $b" | bc) s load $(cut -d' ' -f1 /proc/loadavg)"
done; done; kill $h $x; python3 -I $T/times.py $out
