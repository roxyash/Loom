# heap.sh TAG FRAMES NAME=VALUE... : massif of media-grid-zoom, PKG from env, the driver draws nothing
. ~/kit/env.sh; t=$1 n=$2; shift 2; o=$R/heap/$t; mkdir -p $o; rm -f $o/*; export GPUI_RENDERER=wgpu LP_NO_RAST=1 SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/d > /dev/null 2>&1 & x=$!; while [ ! -s $o/d ]; do sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $o/d)
$R/tool/hold media-grid-zoom 3600 > /dev/null 2>&1 & h=$!
(cd $R/pkg/${PKG:-thread} && env "$@" valgrind --tool=massif --depth=22 --threshold=0.4 --peak-inaccuracy=0.5 --massif-out-file=$o/m ./LoomDesktop --bench media-grid-zoom --frames $n --json $o/r.json) > $o/log 2>&1
kill $h $x; echo "$t done $(grep -h '^mem_heap_B' $o/m | cut -d= -f2 | sort -n | tail -1)"
