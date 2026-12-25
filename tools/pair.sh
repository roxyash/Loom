#!/bin/bash
# pair.sh SCENE TICKS RUN... : pictures of all 240 steps of SCENE, byte for byte against the first RUN. RUN = PKG[+][:NAME=VALUE...], a + is a second run
# of the same package (main against main+ first: that is the noise). TICKS: steps whose raw pictures are compared pixel by pixel, or -.
scene=$1; ticks=$2; shift 2; : "${R:=$HOME/r}"; export R T=$(cd "$(dirname "$0")" && pwd); out=$R/shots${GPUI_RENDERER:+-$GPUI_RENDERER}/$scene; mkdir -p $out $R/tool
export GPUI_RENDERER=${GPUI_RENDERER:-wgpu} SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
one() {
  IFS=: read -r who sets <<< "$1"; pkg=${who%+}; tag=$(echo "$1" | tr ':=,' '-__'); rm -f $out/$tag.*
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out/$tag.display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $out/$tag.display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $out/$tag.display); $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!; began=$(date +%s); IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && exec env LOOM_SHOTS=$ticks:$out/$tag "${pairs[@]}" ./LoomDesktop --bench $scene --frames 240 --json $out/$tag.json) > $out/$tag.log 2>&1
  echo "$scene run $tag rc $? $(( $(date +%s) - began )) s, $(cat $R/pkg/$pkg/commit)"; tail -4 $out/$tag.log | cut -c1-300; kill $h $x 2>/dev/null
}
for run in "$@"; do (one "$run") & [ "${ONE:-}" = 1 ] && wait; done; wait
python3 -I $T/clean-pair.py $out $ticks $(for run in "$@"; do echo "$run" | tr ':=,' '-__'; done)
