#!/bin/bash
# stuck.sh PKG TAG NAME=VALUE... : a scrolling window is hidden (scratchpad) and then closed on sway; how long the program needs to end, and where its threads stand
: "${R:=$HOME/r}"; pkg=$1 tag=$2; shift 2; o=$R/stuck/$tag; rm -rf $o; mkdir -p $o; S=$(mktemp -d /tmp/sw.XXXXXX); bash $HOME/kit/sway.sh $S 1 1800 1500 > /dev/null; . $S/env; unset DISPLAY
export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); mkfifo $S/ptr; $R/tool/vptr 1800 1500 < $S/ptr & exec 7> $S/ptr
cd $R/pkg/$pkg; env "$@" ./LoomDesktop $R/hand/hand.loom --size 700x600 --render-thread > $o/log 2>&1 7>&- & p=$!
for i in $(seq 60); do swaymsg -t get_tree | grep -q '"name": "Hand"' && break; sleep .2; done; swaymsg -q '[title="Hand"] move absolute position 20 20'; sleep 1.5; echo "move 300 400" >&7
(for i in $(seq 60); do echo "wheel 1" >&7; sleep .02; done) & s=$!; sleep .5; swaymsg -q '[title="Hand"] move scratchpad'; wait $s; sleep 1
for n in "720 610" "790 650" "800 680" "760 620"; do swaymsg -q "[title=\"Hand\"] resize set $n"; sleep .3; done; sleep 1; t=$(grep -l loom-render /proc/$p/task/*/comm | head -1 | cut -d/ -f5); echo "$tag hidden: render thread $t in $(cat /proc/$p/task/$t/wchan)"
b=$(date +%s%N); swaymsg -q '[title="Hand"] kill'; for i in $(seq 120); do kill -0 $p 2>/dev/null || break; sleep .1; done; kill -0 $p 2>/dev/null && { r="STILL RUNS after"; gdb -p $p -batch -ex "thread apply all bt 14" > $o/bt 2>/dev/null; kill -9 $p; } || { wait $p; r="ended rc $? after"; }
echo "$tag program $r $(( ($(date +%s%N)-b)/1000000 )) ms"; grep -v "glass" $o/log | head -4; exec 7>&-; kill $(cat $S/pid)
