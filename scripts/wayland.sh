#!/bin/bash
# wayland.sh SCENE SCALE RUN... : pictures of all 240 steps from a headless sway by grim; every RUN (PKG[+][:NAME=VALUE...]) against the first
scene=$1 scale=$2; shift 2; : "${R:=$HOME/r}"; K=$HOME/kit; out=$R/wayland/$scene-$scale; mkdir -p $out
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
one() { IFS=: read -r who sets <<< "$1"; pkg=${who%+}; tag=$(echo "$1" | tr ':=,' '-__'); o=$out/$tag; rm -rf $o; mkdir -p $o; S=$(mktemp -d /tmp/sw.XXXXXX); bash $K/sway.sh $S $scale ${OUT:-1920 1440} > /dev/null; . $S/env; IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && unset DISPLAY && exec env SHOT_DIR=$o LD_PRELOAD=$R/tool/shotw.so "${pairs[@]}" timeout 500 ./LoomDesktop --bench $scene --frames 240 --json $o/report.json) > $o/log 2>&1
  echo "$scene scale $scale $tag rc $? pictures $(ls $o | grep -c png), jobs $(grep -c ^apart-job $o/log), last $(grep ^apart-job $o/log | tail -1)"; kill $(cat $S/pid); }
for run in "$@"; do (one "$run") & [ "${ONE:-}" = 1 ] && wait; done; wait
first=$(echo "$1" | tr ':=,' '-__'); shift; for run in "$@"; do python3 -I $K/tools/diffpng.py $out/$first $out/$(echo "$run" | tr ':=,' '-__'); done
