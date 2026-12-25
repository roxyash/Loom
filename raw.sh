# raw.sh PKG:SETS TICKS TAG : raw pictures of TICKS in ~/r/raw/TAG
export R=~/r GPUI_RENDERER=wgpu SWIFT_DETERMINISTIC_HASHING=1 VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; unset WAYLAND_DISPLAY; mkdir -p ~/r/raw; IFS=: read -r pkg sets <<< "$1"
cd $R/pkg/$pkg; env LOOM_SHOTS=$2:$HOME/r/raw/$3 $sets timeout 200 xvfb-run -a -s '-screen 0 1920x1440x24' ./LoomDesktop --bench ${SCENE:-search-typing} --frames 240 --json ~/r/raw/$3.json > ~/r/raw/$3.log 2>&1
