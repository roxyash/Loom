#!/bin/bash
# window.sh SCENE RUN... : pictures of the real window, read from the X server, at all 240 steps; every RUN is compared with the first, byte for byte.
# RUN = PKG[+][:NAME=VALUE...], a + is a second run of the same package. Needs zlib1g-dev and libx11-dev. For a program whose window another thread draws.
scene=$1; shift; : "${R:=$HOME/r}"; export R T=$(cd "$(dirname "$0")" && pwd); out=$R/window/$scene; mkdir -p $out $R/tool
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
[ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
cc -shared -fPIC -O2 -o $R/tool/shot.so $T/shot.c -ldl -lX11 -lz && cc -O2 -o $R/tool/diff $T/diff.c -lz || exit 1
one() {
  IFS=: read -r who sets <<< "$1"; pkg=${who%+}; tag=$(echo "$1" | tr ':=,' '-__'); o=$out/$tag; rm -rf $o; mkdir -p $o
  Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/display > /dev/null 2>&1 & x=$!
  for i in $(seq 100); do [ -s $o/display ] && break; sleep 0.1; done
  export DISPLAY=:$(tr -d '[:space:]' < $o/display); { case "$tag" in *LATE*) sleep 2.2;; esac; exec $R/tool/hold $scene 3600; } > /dev/null 2>&1 & h=$!; IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && exec env SHOT_DIR=$o SHOT_TITLE=$scene LD_PRELOAD=$R/tool/shot.so "${pairs[@]}" ./LoomDesktop --bench $scene --frames 240 --json $o/report.json) > $o/log 2>&1
  echo "$scene run $tag rc $? pictures $(ls $o | grep -c '\.z$'), jobs $(grep -c ^apart-job $o/log), last: $(grep ^apart-job $o/log | tail -1), effect lines $(grep -c '^apart: ' $o/log)"
  kill $h $x 2>/dev/null
}
for run in "$@"; do (one "$run") & [ "${ONE:-}" = 1 ] && wait; done; wait
cd $out; first=$(echo "$1" | tr ':=,' '-__'); shift; for run in "$@"; do $R/tool/diff "$first" "$(echo "$run" | tr ':=,' '-__')"; done
