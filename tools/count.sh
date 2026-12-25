#!/bin/bash
# count.sh PKG:SCENE[:NAME=VALUE...] ... : callgrind, user instructions of the main thread, one part per step of the 240 steps
# JOBS programs at a time (default 2). Numbers: $R/cg/TAG/frames.json, table at the end. LP_NO_RAST=1: the software driver draws nothing.
: "${R:=$HOME/r}"; export R T=$(cd "$(dirname "$0")" && pwd)
export GPUI_RENDERER=${GPUI_RENDERER:-wgpu} SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
[ "${RAST:-}" = 1 ] || export LP_NO_RAST=1
mkdir -p $R/cg $R/tool; [ -e $R/tool/start.so ] || cc -shared -fPIC -O2 -o $R/tool/start.so $T/start.c -ldl || exit 1
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
one() {
  IFS=: read -r pkg scene sets <<< "$1"; tag=$(echo "$1" | tr ':=,' '-__'); out=$R/cg/$tag; rm -rf $out; mkdir -p $out
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $out/display); began=$(date +%s); IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && exec env LD_PRELOAD=$R/tool/start.so "${pairs[@]}" valgrind --tool=callgrind --instr-atstart=no --fair-sched=yes --separate-threads=yes --dump-line=no '--dump-before=*loom_flight_mark*' --callgrind-out-file=$out/cg ./LoomDesktop --bench $scene --frames 240 --json $out/report.json) > $out/log 2>&1 & v=$!
  $R/tool/hold $scene 3600 > $out/focus 2>&1 & h=$!
  python3 -I $T/reap.py $out $v > $out/reap.log 2>&1 & r=$!
  wait $v; rc=$?; touch $out/ended; wait $r; kill $h $x 2>/dev/null
  echo "$tag rc $rc, $(tail -1 $out/reap.log), $(( $(date +%s) - began )) s, $(cat $R/pkg/$pkg/commit)"; [ $rc = 0 ] || tail -5 $out/log
}
export -f one
printf '%s\n' "$@" | xargs -P ${JOBS:-2} -I{} bash -c 'one "{}"'
for a in "$@"; do f="$f $R/cg/$(echo "$a" | tr ':=,' '-__')/frames.json"; done
python3 -I $T/clean-table.py $f
