#!/bin/bash
# clock.sh SCENE ROUNDS RUN... : processor time of ALL threads per step (report.processMs / 260), one program at a time, the RUNs in turns. RUN = PKG[:NAME=VALUE...]
# For looking only: the table of record is counted by total.sh.
scene=$1; rounds=$2; shift 2; : "${R:=$HOME/r}"; export R T=$HOME/kit/tools GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
o=$R/clock; mkdir -p $o $R/tool; [ -e $R/tool/hold ] || cc -O2 -o $R/tool/hold $T/hold.c -lX11 || exit 1
rm -f $o/display; Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $o/display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/display)
$R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
for n in $(seq $rounds); do for run in "$@"; do tag=$(echo "$run" | tr ':=,+/' '-____'); IFS=: read -r pkg sets <<< "$run"; IFS=: read -ra pairs <<< "$sets"
  (cd $R/pkg/$pkg && exec env "${pairs[@]}" ./LoomDesktop --bench $scene --frames 240 --json $o/$scene-$tag-$n.json) > $o/$tag.log 2>&1 || { echo "$run failed"; tail -3 $o/$tag.log; }
done; done; kill $h $x
python3 -I - $o $scene $rounds "$@" <<'P'
import json, sys, statistics as st
o, scene, rounds = sys.argv[1], sys.argv[2], int(sys.argv[3]); base = None
for run in sys.argv[4:]:
    tag = run.translate(str.maketrans(":=,+/", "-____")); v = [json.load(open(f"{o}/{scene}-{tag}-{n}.json"))["processMs"] / 260 for n in range(1, rounds + 1)]
    base = base or v; ratio = [b / a for a, b in zip(base, v)]
    print(f"{run:44s} {st.median(v):7.2f} ms  {(st.median(ratio) - 1) * 100:+6.1f} %  ({(min(ratio) - 1) * 100:+.1f} to {(max(ratio) - 1) * 100:+.1f})")
P
