# trace.sh SCENE : throwaway trace build, one line per event
. ~/env.sh; T=~/kit/tools; o=$R/trace; mkdir -p $o; s=$1; rm -f $o/disp-$s
export GPUI_RENDERER=wgpu LP_NO_RAST=1 SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; unset WAYLAND_DISPLAY
Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $o/disp-$s >/dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $o/disp-$s ] && break; sleep 0.1; done
export DISPLAY=:$(tr -d '[:space:]' < $o/disp-$s); $R/tool/hold $s 3600 >/dev/null 2>&1 & h=$!
cd ~/r/tree-debug/Devkit/desktop; timeout 250 .build/debug/LoomDesktop --bench $s --frames 240 --json $o/$s.json > $o/$s.log 2>&1; echo rc $?; kill $h $x
