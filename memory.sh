#!/bin/bash
# memory.sh SCENE ROUNDS PKG... : peak memory (VmHWM) and private memory just before the end, KB, packages in turns, one at a time
scene=$1; rounds=$2; shift 2; : "${R:=$HOME/r}"; T=$(cd "$(dirname "$0")" && pwd); out=$R/memory/$scene; mkdir -p $out $R/tool
export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST LOOM_SHOTS
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $out/display ] && break; sleep 0.1; done
export DISPLAY=:$(tr -d '[:space:]' < $out/display)
for r in $(seq $rounds); do
  order="$*"; [ $((r % 2)) = 0 ] && order=$(echo $order | tr ' ' '\n' | tac | tr '\n' ' ')
  for p in $order; do
    $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
    python3 -I $T/memory.py $R/pkg/$p $scene $out/$p.$r.json | sed "s/^/$scene $p round $r: /"
    kill $h 2>/dev/null; wait $h 2>/dev/null
  done
done
kill $x
