# the same steps while the software driver draws no pixels: what is left is the main thread without its neighbours in the caches and on the cores
export R=~/r NB=~/nat/Benchmarks/NativeBaseline; cd ~/v; . scripts/sides.sh
q() { echo "env LP_NO_RAST=1 GPUI_RENDERER=wgpu $R/pkg/$1/LoomDesktop"; }
one() { python3 scripts/rounds.py cpu data/noraster $1 ${ROUNDS:-3} 2,3 "loom=$(q main)" "candidate=$(q $2)" "gtk-4.20=env LP_NO_RAST=1 $PWD/scripts/gtk420.sh" || exit 1; }
one media-grid-fling fling; one search-typing search; one media-grid-zoom zoom
