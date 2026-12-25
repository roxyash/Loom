#!/bin/bash
# count-qt.sh SCENE... : callgrind for the Qt program, user instructions per step of the 240 steps, main thread and render thread
# only the main thread is cut into steps (a dump by function takes the thread that calls it), so BASIC=1 is the run where drawing is counted too. Step f is part f + 32. JOBS at a time (default 2). BASIC=1: basic render loop, everything on the main thread
: "${R:=$HOME/r}"; export R K=${K:-$HOME/kit/tools} H=$(cd "$(dirname "$0")" && pwd)
export LP_NO_RAST=1 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json QT_QPA_PLATFORM=xcb QT_HASH_SEED=0; unset WAYLAND_DISPLAY
[ -n "$BASIC" ] && export QSG_RENDER_LOOP=basic
mkdir -p $R/cg $R/tool; [ -e $R/tool/start.so ] || cc -shared -fPIC -O2 -o $R/tool/start.so $K/start.c -ldl || exit 1
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $K/hold.c -lX11 || exit 1
one() {
  scene=$1; out=$R/cg/qt${BASIC:+-basic}-$scene; rm -rf $out; mkdir -p $out
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $out/display); began=$(date +%s)
  env LD_PRELOAD=$R/tool/start.so:$NB/out/meter/libframe_meter.so valgrind --tool=callgrind --instr-atstart=no --fair-sched=yes --separate-threads=yes --dump-line=no '--dump-before=*frame_meter_mark*' --callgrind-out-file=$out/cg \
    $NB/out/qt/native-baseline --scene $scene --data $NB/out/data --frames 240 --settle 5 --pace 0 > $out/log 2>&1 & v=$!
  $R/tool/hold $scene 3600 > $out/focus 2>&1 & h=$!
  python3 -I $H/reap-qt.py $out $v > $out/reap.log 2>&1 & r=$!
  wait $v; rc=$?; touch $out/ended; wait $r; kill $h $x 2>/dev/null
  echo "$scene rc $rc, $(tail -1 $out/reap.log), $(( $(date +%s) - began )) s"; [ $rc = 0 ] || tail -5 $out/log
}
export -f one; printf '%s\n' "$@" | xargs -P ${JOBS:-2} -I{} bash -c 'one "{}"'
