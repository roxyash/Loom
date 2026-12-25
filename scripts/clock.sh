#!/bin/bash
# clock.sh OUT SCENE CLEAN SIDE... : rounds in turns until CLEAN rounds count (clean.py's rule: no play lost 1 % or more to the host), at most three times as many. SIDE: on, wide (allw on), off, main, gtk
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh; out=$1 scene=$2 want=$3; shift 3
on="env LOOM_APART=1 GPUI_RENDERER=cpu LOOM_APART_TICK=0"; list=()
for s in "$@"; do case $s in
  on) list+=("all-on=$on $R/pkg/all/LoomDesktop");; wide) list+=("allw-on=$on $R/pkg/allw/LoomDesktop");; off) list+=("all-off=$(loom all)");; main) list+=("main=$(loom main)");; gtk) list+=("$GTK420");; esac; done
pgrep -x 'swift-frontend|rustc|cargo|clang' > /dev/null && { echo "a build runs, no clock"; exit 1; }
f=$out/cpu-$scene.jsonl
good() { [ -e $f ] && python3 -I -c 'import json,sys; print(sum(all(v["stolen"] < v["seconds"] * 10 for v in t.values()) for t in map(json.loads, open(sys.argv[1]))))' $f || echo 0; }
while [ $(good) -lt $want ]; do n=$( [ -e $f ] && wc -l < $f || echo 0); [ $n -ge $((want * 3)) ] && { echo "gave up at $n rounds"; break; }
  START=$n python3 scripts/rounds.py cpu $out $scene $((want - $(good))) 2,3 "${list[@]}" || exit 1; done; echo "$scene: $(good) clean of $(wc -l < $f), $(date -u +%H:%M)"
