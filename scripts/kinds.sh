# kinds.sh PKG SCENE NAME=VALUE... : kinds.py beside one run
p=$1 s=$2; shift 2; export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
t=$(mktemp -d); Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $t/d > /dev/null 2>&1 & x=$!; while [ ! -s $t/d ]; do sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $t/d)
~/r/tool/hold $s 600 > /dev/null 2>&1 & h=$!
cd ~/r/pkg/$p; env "$@" taskset -c 2,3 ./LoomDesktop --bench $s --frames 240 --json $t/r.json > $t/log 2>&1 & a=$!
python3 -I ~/kit/kinds.py $a; wait $a; echo "   $p $s $* peakMegabytes $(python3 -Ic "import json,sys;print(round(json.load(open(sys.argv[1]))['peakMegabytes'],1))" $t/r.json)"; kill $h $x
