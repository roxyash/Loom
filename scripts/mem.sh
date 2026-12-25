#!/bin/bash
# mem.sh SCENE ROUNDS PKG... : peak memory (VmHWM as the bench reports it) and settled memory, the packages in turns, two programs at a time
: "${R:=$HOME/r}"; export R scene=$1 n=$2; shift 2; mkdir -p $R/mem; T=~/kit/tools
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY LP_NO_RAST
one() { o=$R/mem/$scene-$1-$2; rm -f $o.*; Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o.display > /dev/null 2>&1 & x=$!
 for i in $(seq 100); do [ -s $o.display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o.display); $R/tool/hold $scene 600 > /dev/null 2>&1 & h=$!
 (cd $R/pkg/$1 && ./LoomDesktop --bench $scene --frames 240 --json $o.json) > $o.log 2>&1; kill $h $x 2>/dev/null; }
export -f one; for r in $(seq $n); do for p in "$@"; do echo "$p $r"; done; done | xargs -P 2 -L 1 bash -c 'one $0 $1'
python3 - $R/mem $scene $n "$@" <<'P'
import json,sys,statistics as st
f,s,n,*ps=sys.argv[1:]
for p in ps:
    r=[json.load(open(f"{f}/{s}-{p}-{i+1}.json")) for i in range(int(n))]; k=[x["peakMegabytes"] for x in r]
    print(s,p,"peak MB median",round(st.median(k),1),[round(x,1) for x in k],"settled",[x.get("settled") for x in r][0])
P
