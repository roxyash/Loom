#!/bin/bash
# memory.sh SCENE TIMES PKG... : peak and settled memory of the bench report, one program at a time, in turn
scene=$1; times=$2; shift 2; : "${R:=$HOME/r}"; T=$(cd "$(dirname "$0")" && pwd); out=$R/memory; mkdir -p $out
export GPUI_RENDERER=${GPUI_RENDERER:-wgpu} SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $out/display); $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
for i in $(seq $times); do for p in "$@"; do (cd $R/pkg/$p && ./LoomDesktop --bench $scene --frames 240 --json $out/$scene-$p-$i.json) > $out/log 2>&1
  python3 -I -c "import json,sys; r=json.load(open(sys.argv[1])); print(sys.argv[2], sys.argv[3], 'run', sys.argv[4], 'peak %.1f MB' % r['peakMegabytes'], 'settled', r.get('settled'))" $out/$scene-$p-$i.json $scene $p $i; done; done
kill $h $x
