#!/bin/bash
# times.sh SCENE ROUNDS PKG[+][:NAME=VALUE...] ... : runs in turns, each pinned to CORES (default 0,1), nothing else may run beside it. Reports in $R/times/SCENE/TAG/ROUND.json, table by times.py
# RAST=0 sets LP_NO_RAST=1: the software driver draws nothing, its results go to $R/times-norast
scene=$1 rounds=$2; shift 2; : "${R:=$HOME/r}"; export R; T=$(cd "$(dirname "$0")" && pwd); base=$R/times; [ "${RAST:-1}" = 0 ] && { base=$R/times-norast; export LP_NO_RAST=1; }
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
mkdir -p $base/$scene $R/tool; [ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
d=$base/$scene/display; Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $d > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $d ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $d)
$R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
for r in $(seq $rounds); do for run in "$@"; do
  IFS=: read -r who sets <<< "$run"; pkg=${who%+}; tag=$(echo "$run" | tr ':=,' '-__'); o=$base/$scene/$tag; mkdir -p $o; IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && exec env "${pairs[@]}" taskset -c ${CORES:-0,1} ./LoomDesktop --bench $scene --frames 240 --json $o/$r.json) > $o/$r.log 2>&1 || echo "$tag round $r failed: $(tail -2 $o/$r.log)"
done; done; kill $h $x 2>/dev/null
python3 -I $T/times.py $base/$scene $(for a in "$@"; do echo "$a" | tr ':=,' '-__'; done)
