#!/bin/bash
# versus.sh ROUNDS NAME=PKG... : the zoom against GTK 4.20 as in verify-clock (rounds.py, cores 2 and 3, Xorg with the dummy driver), data in ~/v/data
export R=$HOME/r NB=$HOME/nat/Benchmarks/NativeBaseline; rounds=$1; shift; export DISPLAY=:80; unset WAYLAND_DISPLAY GPUI_RENDERER; export VK_ICD_FILENAMES=$(ls /usr/share/vulkan/icd.d/lvp_icd*.json | head -1)
xdpyinfo >/dev/null 2>&1 || { Xorg :80 -config $NB/xorg-dummy.conf -noreset -logfile $R/log/xorg.log > /dev/null 2>&1 & sleep 3; }
for s in "$@"; do a+=("${s%%=*}=env ${ENVS:-GPUI_RENDERER=wgpu} $R/pkg/${s#*=}/LoomDesktop"); done
cd ~/v; python3 $HOME/kit/rounds.py cpu ${OUT:-data/versus} ${SCENE:-media-grid-zoom} $rounds 2,3 "${a[@]}" "gtk-4.20=$HOME/kit/gtk420.sh"
