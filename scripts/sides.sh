# sides of a run: M = package of main, C = package of check-carry-1
export DISPLAY=${DISPLAY:-:80} VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; unset WAYLAND_DISPLAY GPUI_RENDERER
M=$R/pkg/main/LoomDesktop; C=$R/pkg/carry/LoomDesktop; Q=$NB/out/qt/native-baseline
VULKAN=("loom=env GPUI_RENDERER=wgpu $M" "loom-again=env GPUI_RENDERER=wgpu $M"); SHIPPED=("loom-shipped=$M" "loom-shipped-again=$M"); QT=("qt=$Q")
