#!/bin/bash
# handw.sh PKG TAG SCALE [ARGS or NAME=VALUE...] : the same list by hand on a headless sway; pictures of the output by grim
: "${R:=$HOME/r}"; pkg=$1 tag=$2 scale=$3; shift 3; o=$R/hand/$tag; rm -rf $o; mkdir -p $o; envs=(); args=(); for a in "$@"; do case $a in *=*) envs+=("$a");; *) args+=("$a");; esac; done
S=$(mktemp -d /tmp/sw.XXXXXX); W=1800 H=1500; bash $HOME/kit/sway.sh $S $scale $W $H > /dev/null; . $S/env; unset DISPLAY; export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
lw=$(python3 -c "print(int($W/$scale))") lh=$(python3 -c "print(int($H/$scale))"); mkfifo $S/ptr; $R/tool/vptr $lw $lh < $S/ptr & exec 7> $S/ptr; sleep .3
(cd $R/pkg/$pkg && exec env "${envs[@]}" ./LoomDesktop $R/hand/hand.loom --size 700x600 --verbose "${args[@]}") > $o/log 2>&1 7>&- & p=$!
shot() { grim -l 1 $o/$1.png; }; m() { swaymsg -q "$@"; }; at() { echo "move $((X+$1)) $((Y+$2))" >&7; sleep .05; }; wheel() { echo "wheel $1" >&7; }; click() { echo "click $1" >&7; }
for i in $(seq 60); do swaymsg -t get_tree | grep -q '"name": "Hand"' && break; sleep .2; done; X=20 Y=20; m '[title="Hand"] move absolute position 20 20'; sleep .2; shot 00-early; sleep 1.5; shot 01-start

at 300 400; for i in $(seq 10); do wheel 1; done; sleep 1.2; shot a; sleep .3; shot b; sleep 2; shot c; kill $p; kill $(cat $S/pid); exit
(for i in $(seq 40); do wheel 1; sleep .02; done) & s=$!; for n in "720 610" "790 650" "800 680" "780 640" "760 620"; do sleep .12; m "[title=\"Hand\"] resize set $n"; done; wait $s; sleep 1.5; m '[title="Hand"] move absolute position 20 20'; sleep .5; shot 04-resized
at 292 32; click right; sleep .8; shot 05-menu; at 312 72; click left; sleep .6; shot 06-menu-closed
m '[title="Hand"] move scratchpad'; sleep 1; shot 07-hidden; at 300 400; m '[title="Hand"] scratchpad show, move absolute position 20 20'; sleep 1.2; shot 08-shown-again
m '[title="Hand"] fullscreen enable'; sleep 1.2; shot 09-full; m '[title="Hand"] fullscreen disable'; sleep .5; m '[title="Hand"] move absolute position 20 20'; sleep 1; shot 10-back
m '[title="Hand"] focus'; at 208 32; click left; sleep 1.5; m '[title="Second.*"] move absolute position 60 100'; sleep .5; shot 11-second
m '[title="Hand"] focus'; at 600 500; for i in $(seq 30); do wheel -1; done; b=$(date +%s%N); m '[title="Hand"] kill'; for i in $(seq 200); do swaymsg -t get_tree | grep -q '"name": "Hand"' || break; sleep .03; done; echo "closed after $(( ($(date +%s%N)-b)/1000000 )) ms"; sleep .8; shot 12-first-closed
m '[title="Second.*"] kill'; sleep 1.2; if kill -0 $p 2>/dev/null; then echo "program still runs"; kill $p; else wait $p; echo "program ended rc $?"; fi; exec 7>&-; kill $(cat $S/pid); grep -v "^$" $o/log | tail -5
