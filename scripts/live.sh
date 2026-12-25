# live.sh PKG SCENE NAME=VALUE... : resizes and closes a real window in the middle of a scene
p=$1 s=$2; shift 2; export GPUI_RENDERER=wgpu VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
t=$(mktemp -d); Xvfb -displayfd 3 -screen 0 2100x1600x24 3> $t/d > /dev/null 2>&1 & x=$!
while [ ! -s $t/d ]; do sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $t/d)
(cd ~/r/pkg/$p && exec env "$@" timeout 60 ./LoomDesktop --bench $s --frames 3000 --json $t/r.json) > $t/log 2>&1 & a=$!
~/r/tool/live $s; b=$(date +%s%N); wait $a; echo "ended rc $? after $(( ($(date +%s%N) - b) / 1000000 )) ms; $(tail -n 3 $t/log | cut -c1-200)"; kill $x
