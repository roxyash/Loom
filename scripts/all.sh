#!/bin/bash
# all.sh PKG:SCENE[:NAME=VALUE...] ... : callgrind of ALL threads, run of 240 steps minus run of 1 step, divided by 239. LP_NO_RAST=1 on every side.
: "${R:=$HOME/r}"; export R T=$(cd "$(dirname "$0")" && pwd)
export GPUI_RENDERER=wgpu LP_NO_RAST=1 SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
mkdir -p $R/all $R/tool; [ -e $R/tool/start.so ] || cc -shared -fPIC -O2 -o $R/tool/start.so $T/start.c -ldl || exit 1
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
one() {
  n=${1%%@*}; IFS=: read -r pkg scene sets <<< "${1#*@}"; tag=$(echo "${1#*@}" | tr ':=,' '-__'); out=$R/all/$tag/$n; rm -rf $out; mkdir -p $out
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $out/display); IFS=: read -ra pairs <<< "$sets"
  $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
  (cd $R/pkg/$pkg && exec env LD_PRELOAD=$R/tool/start.so "${pairs[@]}" valgrind --tool=callgrind --instr-atstart=no --fair-sched=yes --separate-threads=yes --dump-line=no --callgrind-out-file=$out/cg ./LoomDesktop --bench $scene --frames $n --json $out/report.json) > $out/log 2>&1
  echo "$tag frames $n rc $? $(cat $R/pkg/$pkg/commit) jobs $(grep -c ^apart-job $out/log) last $(grep ^apart-job $out/log | tail -1)"; kill $h $x 2>/dev/null
}
export -f one
for a in "$@"; do echo "240@$a"; echo "1@$a"; done | xargs -P ${JOBS:-4} -I{} bash -c 'one "{}"'
python3 -I $T/all.py $R/all $(for a in "$@"; do echo "$a" | tr ':=,' '-__'; done)
