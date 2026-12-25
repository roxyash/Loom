# sides of a run. needs R and NB
export DISPLAY=${DISPLAY:-:80} VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; unset WAYLAND_DISPLAY GPUI_RENDERER
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
loom() { echo "env GPUI_RENDERER=wgpu $R/pkg/$1/LoomDesktop"; }
MAIN=("loom=$(loom main)" "loom-again=$(loom main)")
GTK420="gtk-4.20=$here/gtk420.sh"; GTK414="gtk-4.14=$NB/out/gtk/native-baseline-gtk"
