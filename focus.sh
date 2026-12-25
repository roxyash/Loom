#!/bin/bash
# focus.sh PKG DELAY... : chat-fling-live with the focus helper started DELAY seconds later, sums only
export R=~/r GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; unset WAYLAND_DISPLAY; o=$R/shots/focus; mkdir -p $o; p=$1; shift
one() { t=$1-$2; Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/$t.d > /dev/null 2>&1 & x=$!; for i in $(seq 100); do [ -s $o/$t.d ] && break; sleep .1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/$t.d)
 (sleep $2; exec $R/tool/hold chat-fling-live 3600 > /dev/null 2>&1) & h=$!
 (cd $R/pkg/$1 && LOOM_SHOTS=-:$o/$t ./LoomDesktop --bench chat-fling-live --frames 240 --json $o/$t.json) > $o/$t.log 2>&1; kill $h $x; pkill -P $h 2>/dev/null; }
for d in "$@"; do one $p $d & done; wait
