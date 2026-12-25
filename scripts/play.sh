# play.sh PKG SCENE OUT [ENV...] : one play without pictures and without callgrind, log in OUT
. ~/kit/env.sh; T=~/kit/tools; pkg=$1 scene=$2 out=$3; shift 3
export GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1); unset WAYLAND_DISPLAY
Xvfb -displayfd 3 -screen 0 1920x1440x24 3> $out.display > /dev/null 2>&1 & x=$!
for i in $(seq 100); do [ -s $out.display ] && break; sleep 0.1; done; export DISPLAY=:$(tr -d '[:space:]' < $out.display); $R/tool/hold $scene 3600 > /dev/null 2>&1 & h=$!
(cd $R/pkg/$pkg && exec env "$@" ./LoomDesktop --bench $scene --frames 240 --json $out.json) > $out 2>&1; echo "$pkg $scene rc $?"; kill $h $x
